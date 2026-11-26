const { test } = require('node:test');
const assert = require('node:assert/strict');
const { TimerEngine, configOf, windowAt, nextWindow } = require('../web/timer.js');
const at = (day = 23, hour = 10, minute = 0, second = 0) => +new Date(2026, 10, day, hour, minute, second);
const advance = (engine, target) => {
  for (let now = engine.lastTick + 60000; now < target; now += 60000) engine.tick(now);
  return engine.tick(target);
};
test('workdays include start and exclude end', () => {
  const c = configOf();
  assert.ok(windowAt(at(23, 9), c));
  assert.equal(windowAt(at(23, 8, 59), c), null);
  assert.equal(windowAt(at(23, 18), c), null);
  assert.equal(windowAt(at(28, 10), c), null);
});
test('overnight window belongs to its starting weekday', () => {
  const c = configOf({ start: '22:00', end: '02:00', days: [5] });
  assert.ok(windowAt(at(27, 23), c));
  assert.ok(windowAt(at(28, 1), c));
  assert.equal(windowAt(at(28, 2), c), null);
  assert.equal(windowAt(at(28, 23), c), null);
});
test('equal start and end gives a 24 hour window', () => {
  const c = configOf({ start: '09:00', end: '09:00', days: [1] });
  assert.ok(windowAt(at(24, 8), c));
  assert.equal(windowAt(at(24, 9), c), null);
});
test('empty days disable automatic reminders', () => {
  const e = new TimerEngine({ config: { days: [] } }, at());
  assert.equal(e.deadline, null);
  assert.equal(advance(e, at(23, 11)), null);
  assert.equal(nextWindow(at(), e.config), null);
});
test('next window skips weekend', () => {
  assert.equal(nextWindow(at(27, 20), configOf()), at(30, 9));
});
test('work interval triggers one full rest and returns to work', () => {
  const e = new TimerEngine({}, at());
  assert.equal(e.seconds(at()), 1200);
  assert.equal(advance(e, at(23, 10, 20)), 'rest');
  assert.equal(e.phase, 'rest'); assert.equal(e.seconds(at(23, 10, 20)), 20);
  assert.equal(e.tick(at(23, 10, 20, 19)), null);
  assert.equal(e.tick(at(23, 10, 20, 20)), 'completed');
  assert.equal(e.phase, 'work'); assert.equal(e.records.length, 1);
  assert.equal(e.records[0].seconds, 20); assert.equal(e.records[0].completed, true);
  assert.equal(e.tick(at(23, 10, 20, 21)), null); assert.equal(e.records.length, 1);
});
test('pause preserves the exact remaining interval', () => {
  const e = new TimerEngine({}, at());
  advance(e, at(23, 10, 4)); e.toggle(at(23, 10, 4));
  assert.equal(e.enabled, false); assert.equal(e.remaining, 960);
  advance(e, at(23, 11)); assert.equal(e.remaining, 960);
  e.toggle(at(23, 11)); assert.equal(e.deadline, at(23, 11, 16));
});
test('outside schedule discards work countdown and waits for next window', () => {
  const e = new TimerEngine({}, at(23, 17, 50));
  assert.equal(advance(e, at(23, 18)), null); assert.equal(e.deadline, null);
  e.tick(at(24, 9)); assert.equal(e.deadline, at(24, 9, 20));
});
test('sleep and clock reversal reset work without overdue bursts', () => {
  const e = new TimerEngine({}, at());
  assert.equal(e.tick(at(23, 11)), null);
  assert.equal(e.seconds(at(23, 11)), 1200);
  assert.equal(e.tick(at(23, 10, 30)), null);
  assert.equal(e.deadline, at(23, 10, 50));
});
test('late normal ticks begin a full rest rather than an expired rest', () => {
  const e = new TimerEngine({ config: { interval: 1 } }, at());
  assert.equal(e.tick(at(23, 10, 1, 5)), 'rest');
  assert.equal(e.seconds(at(23, 10, 1, 5)), 20);
});
test('snooze schedules five minutes and creates no completed record', () => {
  const e = new TimerEngine({}, at());
  e.startRest(at()); e.snooze(at(23, 10, 0, 3));
  assert.equal(e.records.length, 0); assert.equal(e.seconds(at(23, 10, 0, 3)), 300);
  assert.equal(advance(e, at(23, 10, 5, 3)), 'rest');
});
test('manual rest works outside schedule and while reminders are paused', () => {
  const e = new TimerEngine({ enabled: false }, at(28));
  e.startRest(at(28)); assert.equal(e.phase, 'rest');
  e.tick(at(28, 10, 0, 20)); assert.equal(e.records.length, 1);
  assert.equal(e.deadline, null); assert.equal(e.enabled, false);
});
test('changing settings during rest preserves its original duration', () => {
  const e = new TimerEngine({}, at());
  e.startRest(at()); e.update({ ...e.config, duration: 60, interval: 30 }, at(23, 10, 0, 10));
  assert.equal(e.seconds(at(23, 10, 0, 10)), 10);
  e.tick(at(23, 10, 0, 20)); assert.equal(e.records[0].seconds, 20);
  assert.equal(e.seconds(at(23, 10, 0, 20)), 1800);
});
test('early finish records actual time without counting a complete rest', () => {
  const e = new TimerEngine({}, at()); e.startRest(at()); e.finish(at(23, 10, 0, 7));
  assert.deepEqual(e.records[0], { at: at(23, 10, 0, 7), seconds: 7, completed: false });
  e.finish(at(23, 10, 0, 8)); assert.equal(e.records.length, 1);
});
test('finish at deadline counts as completed even before next timer tick', () => {
  const e = new TimerEngine({}, at()); e.startRest(at()); e.finish(at(23, 10, 0, 20));
  assert.equal(e.records[0].completed, true);
});
test('stored settings tolerate malformed fields and preserve records on restart', () => {
  assert.deepEqual(configOf(null), configOf());
  const c = configOf({ interval: Infinity, duration: -3, start: '25:90', days: [1, 1, 8, '2'] });
  assert.equal(c.interval, 20); assert.equal(c.duration, 20); assert.equal(c.start, '09:00'); assert.deepEqual(c.days, [1]);
  const e = new TimerEngine({ records: [null, {}, { at: at(), seconds: 20, completed: true }] }, at());
  const restored = new TimerEngine(e.snapshot(), at(23, 11));
  assert.equal(restored.records.length, 1); assert.equal(restored.seconds(at(23, 11)), 1200);
});
test('changing rest duration keeps the current work deadline', () => {
  const e = new TimerEngine({}, at()); advance(e, at(23, 10, 5));
  const deadline = e.deadline;
  e.update({ ...e.config, duration: 60 }, at(23, 10, 5));
  assert.equal(e.deadline, deadline); assert.equal(e.seconds(at(23, 10, 5)), 900);
});
test('extending the interval preserves elapsed work instead of restarting', () => {
  const e = new TimerEngine({}, at()); advance(e, at(23, 10, 5));
  e.update({ ...e.config, interval: 30 }, at(23, 10, 5));
  assert.equal(e.deadline, at(23, 10, 30)); assert.equal(e.seconds(at(23, 10, 5)), 1500);
});
test('shortening the interval preserves elapsed work and can become due', () => {
  const e = new TimerEngine({}, at()); advance(e, at(23, 10, 8));
  e.update({ ...e.config, interval: 10 }, at(23, 10, 8));
  assert.equal(e.seconds(at(23, 10, 8)), 120);
  e.update({ ...e.config, interval: 5 }, at(23, 10, 8));
  assert.equal(e.tick(at(23, 10, 8)), 'rest');
});
test('interval changes while paused preserve elapsed work to the millisecond', () => {
  const e = new TimerEngine({}, at()); advance(e, at(23, 10, 4, 1));
  e.toggle(at(23, 10, 4, 1) + 250);
  e.update({ ...e.config, interval: 30, duration: 60 }, at(23, 11));
  e.toggle(at(23, 11));
  assert.equal(e.deadline, at(23, 11, 25, 58) + 750);
});
test('sound and still-active schedule changes keep the current work deadline', () => {
  const e = new TimerEngine({}, at()); advance(e, at(23, 10, 5)); const deadline = e.deadline;
  e.update({ ...e.config, sound: false, end: '19:00' }, at(23, 10, 5));
  assert.equal(e.deadline, deadline);
});
test('duration changes preserve a snoozed reminder deadline', () => {
  const e = new TimerEngine({}, at()); e.startRest(at()); e.snooze(at());
  advance(e, at(23, 10, 2)); const deadline = e.deadline;
  e.update({ ...e.config, duration: 60 }, at(23, 10, 2));
  assert.equal(e.deadline, deadline); assert.equal(e.seconds(at(23, 10, 2)), 180);
});
test('sleep after a settings change starts a full new work interval', () => {
  const e = new TimerEngine({}, at()); advance(e, at(23, 10, 5));
  e.update({ ...e.config, duration: 60 }, at(23, 10, 5));
  e.tick(at(23, 11)); assert.equal(e.seconds(at(23, 11)), 1200);
});
