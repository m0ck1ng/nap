(function (root) {
  'use strict';
  const defaults = { interval: 20, duration: 20, start: '09:00', end: '18:00', days: [1, 2, 3, 4, 5], sound: true };
  function configOf(value = {}) {
    if (!value || typeof value !== 'object') value = {};
    const number = (n, fallback, min, max) => Number.isFinite(Number(n)) && Number(n) >= min && Number(n) <= max ? Math.round(Number(n)) : fallback;
    const time = t => typeof t === 'string' && /^([01]\d|2[0-3]):[0-5]\d$/.test(t);
    return {
      interval: number(value.interval, 20, 1, 180), duration: number(value.duration, 20, 5, 600),
      start: time(value.start) ? value.start : defaults.start, end: time(value.end) ? value.end : defaults.end,
      days: Array.isArray(value.days) ? [...new Set(value.days.filter(d => Number.isInteger(d) && d >= 0 && d <= 6))].sort() : [...defaults.days],
      sound: typeof value.sound === 'boolean' ? value.sound : true
    };
  }
  const minutes = t => Number(t.slice(0, 2)) * 60 + Number(t.slice(3));
  // An overnight window belongs to the weekday on which it starts.
  function windowAt(now, config) {
    const current = new Date(now);
    for (const offset of [-1, 0]) {
      const start = new Date(current); start.setDate(start.getDate() + offset);
      start.setHours(Math.floor(minutes(config.start) / 60), minutes(config.start) % 60, 0, 0);
      if (!config.days.includes(start.getDay())) continue;
      const end = new Date(start);
      end.setHours(Math.floor(minutes(config.end) / 60), minutes(config.end) % 60, 0, 0);
      if (minutes(config.end) <= minutes(config.start)) end.setDate(end.getDate() + 1);
      if (now >= +start && now < +end) return { start: +start, end: +end };
    }
    return null;
  }
  function nextWindow(now, config) {
    for (let offset = 0; offset <= 7; offset++) {
      const start = new Date(now); start.setDate(start.getDate() + offset);
      start.setHours(Math.floor(minutes(config.start) / 60), minutes(config.start) % 60, 0, 0);
      if (+start > now && config.days.includes(start.getDay())) return +start;
    }
    return null;
  }
  class TimerEngine {
    constructor(saved = {}, now = Date.now()) {
      this.config = configOf(saved.config);
      this.enabled = typeof saved.enabled === 'boolean' ? saved.enabled : true;
      this.records = Array.isArray(saved.records) ? saved.records.filter(r => r && Number.isFinite(r.at) && Number.isFinite(r.seconds) && r.seconds > 0).slice(-1000) : [];
      this.phase = 'work'; this.deadline = null; this.remaining = this.config.interval * 60;
      this.restStarted = null; this.restDuration = this.config.duration; this.lastTick = now;
      this.tick(now);
    }
    snapshot() { return { config: this.config, enabled: this.enabled, records: this.records }; }
    active(now) { return windowAt(now, this.config); }
    seconds(now) { return Math.max(0, Math.ceil(this.deadline !== null ? (this.deadline - now) / 1000 : this.remaining)); }
    tick(now) {
      const sleepGap = now - this.lastTick > 120000 || now < this.lastTick;
      this.lastTick = now;
      if (this.phase === 'rest') {
        if (now >= this.deadline) { this.finish(now, true); return 'completed'; }
        return null;
      }
      if (!this.enabled) return null;
      if (!this.active(now)) { this.deadline = null; this.remaining = this.config.interval * 60; return null; }
      // Waking from sleep starts a fresh work interval, never a queue of missed reminders.
      if (sleepGap) this.remaining = this.config.interval * 60;
      if (sleepGap || !this.deadline) this.deadline = now + this.remaining * 1000;
      if (now >= this.deadline) { this.startRest(now); return 'rest'; }
      return null;
    }
    toggle(now) {
      if (this.phase === 'rest') return;
      this.remaining = this.deadline !== null ? (this.deadline - now) / 1000 : this.remaining;
      this.enabled = !this.enabled;
      this.deadline = this.enabled && this.active(now) ? now + this.remaining * 1000 : null;
      this.lastTick = now;
    }
    update(value, now) {
      const previousInterval = this.config.interval;
      const wasActive = this.active(now);
      const remaining = this.deadline !== null ? (this.deadline - now) / 1000 : this.remaining;
      this.config = configOf(value);
      if (this.phase !== 'rest') {
        const active = this.active(now);
        if (!active || !wasActive) {
          this.remaining = this.config.interval * 60;
          this.deadline = this.enabled && active ? now + this.remaining * 1000 : null;
        } else {
          const delta = (this.config.interval - previousInterval) * 60;
          this.remaining = remaining + delta;
          if (this.deadline !== null) this.deadline += delta * 1000;
        }
      }
      this.lastTick = now;
    }
    startRest(now) {
      if (this.phase === 'rest') return;
      this.phase = 'rest'; this.restDuration = this.config.duration;
      this.restStarted = now; this.deadline = now + this.restDuration * 1000;
    }
    finish(now, completed = false) {
      if (this.phase !== 'rest') return;
      completed = completed || now >= this.deadline;
      const seconds = completed ? this.restDuration : Math.min(this.restDuration, Math.floor((now - this.restStarted) / 1000));
      if (seconds > 0) this.records.push({ at: now, seconds, completed });
      this.records = this.records.slice(-1000);
      this.phase = 'work'; this.restStarted = null; this.remaining = this.config.interval * 60;
      this.deadline = this.enabled && this.active(now) ? now + this.remaining * 1000 : null;
      this.lastTick = now;
    }
    snooze(now) {
      if (this.phase !== 'rest') return;
      this.phase = 'work'; this.restStarted = null; this.remaining = 5 * 60;
      this.deadline = this.enabled && this.active(now) ? now + this.remaining * 1000 : null;
      this.lastTick = now;
    }
  }
  const api = { TimerEngine, configOf, windowAt, nextWindow, defaults };
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.RestTimer = api;
})(typeof window !== 'undefined' ? window : globalThis);
