(() => {
  'use strict';
  const $ = id => document.getElementById(id);
  const storageKey = 'xiuxian.v1';
  let saved = {};
  try { saved = JSON.parse(localStorage.getItem(storageKey) || '{}'); } catch {}
  const engine = new RestTimer.TimerEngine(saved && typeof saved === 'object' ? saved : {});
  let toastTimeout, saveTimeout, audioContext, previousFocus, lastDay;
  const dateKey = date => `${date.getFullYear()}-${date.getMonth() + 1}-${date.getDate()}`;
  const formatTime = n => `${String(Math.floor(n / 60)).padStart(2, '0')}:${String(n % 60).padStart(2, '0')}`;
  const clock = n => new Date(n).toLocaleTimeString('zh-CN', { hour: '2-digit', minute: '2-digit', hour12: false });
  function toast(message) {
    clearTimeout(toastTimeout); $('toast').querySelector('span').textContent = message; $('toast').hidden = false;
    toastTimeout = setTimeout(() => { $('toast').hidden = true; }, 3500);
  }
  function persist(showSaved = false) {
    try {
      localStorage.setItem(storageKey, JSON.stringify(engine.snapshot()));
      $('save-state').classList.remove('error');
      $('save-state').innerHTML = '<svg class="icon"><use href="#i-check"/></svg>已保存';
      if (showSaved) { clearTimeout(saveTimeout); saveTimeout = setTimeout(() => toast('设置已保存'), 220); }
    } catch {
      $('save-state').classList.add('error'); $('save-state').textContent = '保存失败';
      toast('设置暂时无法保存，请检查设备存储空间。');
    }
  }
  function sound() {
    if (!engine.config.sound) return;
    try {
      audioContext ||= new (window.AudioContext || window.webkitAudioContext)();
      audioContext.resume();
      [659.25, 880].forEach((frequency, i) => {
        const oscillator = audioContext.createOscillator(), gain = audioContext.createGain();
        oscillator.connect(gain); gain.connect(audioContext.destination);
        oscillator.frequency.value = frequency;
        const at = audioContext.currentTime + i * .15;
        gain.gain.setValueAtTime(0, at); gain.gain.linearRampToValueAtTime(.09, at + .015); gain.gain.exponentialRampToValueAtTime(.001, at + .4);
        oscillator.start(at); oscillator.stop(at + .4);
      });
    } catch {}
  }
  document.addEventListener('pointerdown', () => {
    if (!audioContext) {
      try { audioContext = new (window.AudioContext || window.webkitAudioContext)(); } catch {}
    }
  }, { once: true });
  function openRest(automatic = false) {
    if ($('rest-dialog').open) return;
    previousFocus = document.activeElement;
    render(Date.now()); $('rest-dialog').showModal();
    sound();
    if (automatic) {
      if ('Notification' in window && Notification.permission === 'granted') {
        try {
          const notification = new Notification('休息一下', { body: `给眼睛 ${engine.restDuration} 秒的小假期，看看远处吧。`, icon: 'assets/logo.svg', tag: 'xiuxian-rest' });
          notification.onclick = () => { window.focus(); notification.close(); };
          setTimeout(() => notification.close(), engine.restDuration * 1000);
        } catch {}
      }
    }
  }
  function closeRest() {
    if ($('rest-dialog').open) $('rest-dialog').close();
    previousFocus?.focus?.();
  }
  function finishRest() {
    engine.finish(Date.now()); closeRest(); persist(); renderStats(); render(Date.now());
    toast('休息结束，带着好状态继续吧！');
  }
  function renderStats() {
    const now = new Date(), today = dateKey(now);
    lastDay = today;
    const todayRecords = engine.records.filter(r => dateKey(new Date(r.at)) === today);
    $('stat-count').textContent = todayRecords.filter(r => r.completed).length;
    const seconds = todayRecords.reduce((sum, r) => sum + r.seconds, 0);
    $('stat-time').textContent = seconds >= 60 ? (Math.round(seconds / 6) / 10).toString() : seconds;
    $('stat-time-unit').textContent = seconds >= 60 ? '分钟' : '秒';
    const days = new Set(engine.records.filter(r => r.completed).map(r => dateKey(new Date(r.at))));
    let streak = 0, cursor = new Date(now);
    if (!days.has(dateKey(cursor))) cursor.setDate(cursor.getDate() - 1);
    while (days.has(dateKey(cursor))) { streak++; cursor.setDate(cursor.getDate() - 1); }
    $('stat-streak').textContent = streak;
    $('today-label').textContent = now.toLocaleDateString('zh-CN', { month: 'long', day: 'numeric', weekday: 'long' });
    renderHistory();
  }
  function renderHistory() {
    const list = $('history-list'); list.replaceChildren();
    $('history-total').textContent = `${engine.records.length} 次休息`;
    if (!engine.records.length) {
      list.innerHTML = '<div class="empty-history"><svg class="icon"><use href="#i-leaf"/></svg><h3>暂无休息记录</h3><p>完成一次休息，就会在这里留下记录。</p><button class="button primary" id="history-first-rest">现在休息一下 <svg class="icon"><use href="#i-arrow"/></svg></button></div>';
      $('history-first-rest').addEventListener('click', () => { engine.startRest(Date.now()); openRest(); });
      return;
    }
    for (const record of engine.records.slice(-100).reverse()) {
      const row = document.createElement('div'); row.className = 'history-row';
      row.innerHTML = `<div><span class="history-check"><svg class="icon"><use href="#i-${record.completed ? 'check' : 'clock'}"/></svg></span><div><strong>${record.completed ? '好好休息了一会儿' : '提前结束的小休息'}</strong><small></small></div></div><span></span>`;
      row.querySelector('small').textContent = new Date(record.at).toLocaleString('zh-CN', { month: 'long', day: 'numeric', hour: '2-digit', minute: '2-digit', hour12: false });
      row.lastElementChild.textContent = `${record.seconds} 秒`; list.append(row);
    }
    if (engine.records.length > 100) { const note = document.createElement('p'); note.className = 'field-note'; note.textContent = '显示最近 100 次休息。'; list.append(note); }
  }
  function scheduleText() {
    const days = engine.config.days;
    let label = days.length === 7 ? '每天' : [1, 2, 3, 4, 5].every(d => days.includes(d)) && days.length === 5 ? '工作日' : days.length ? `周${[1, 2, 3, 4, 5, 6, 0].filter(d => days.includes(d)).map(d => ['日', '一', '二', '三', '四', '五', '六'][d]).join('、')}` : '未选择提醒日期';
    return days.length ? `${label} ${engine.config.start}–${engine.config.end} 生效` : label;
  }
  function render(now) {
    const active = engine.active(now), resting = engine.phase === 'rest', enabled = engine.enabled;
    const closing = !resting && enabled && active && engine.deadline >= active.end;
    const displaySeconds = resting ? engine.config.interval * 60 : closing ? Math.max(0, Math.ceil((active.end - now) / 1000)) : engine.seconds(now);
    document.body.dataset.phase = resting ? 'rest' : !enabled ? 'paused' : active ? 'work' : 'waiting';
    $('timer-status').className = `pill ${enabled ? 'green' : 'yellow'}`;
    $('timer-status').innerHTML = `<span class="status-dot" style="background:var(--${enabled ? 'green' : 'yellow'})"></span>${resting ? '正在休息' : !enabled ? '提醒已暂停' : active ? '提醒已开启' : '等待生效'}`;
    $('work-countdown').textContent = formatTime(displaySeconds);
    $('dial-label').textContent = resting ? '眼睛正在放小假' : !enabled ? '暂停一下，按自己的节奏' : !active ? '下个时段，继续关照眼睛' : closing ? '距离本时段结束还有' : '距离下次休息还有';
    $('dial-unit').textContent = resting ? '休息后，重新出发' : '分钟 : 秒';
    $('timer-description').textContent = `每专注 ${engine.config.interval} 分钟，给眼睛 ${engine.config.duration} 秒的小假期。`;
    const ratio = Math.min(1, displaySeconds / (engine.config.interval * 60));
    $('work-progress').style.strokeDashoffset = (1 - ratio) * 703.717;
    $('pause-timer').querySelector('span').textContent = enabled ? '暂停提醒' : '继续提醒';
    $('pause-timer').querySelector('use').setAttribute('href', enabled ? '#i-pause' : '#i-play');
    $('pause-timer').disabled = resting; $('start-rest').disabled = resting;
    $('schedule-summary').textContent = scheduleText();
    const next = RestTimer.nextWindow(now, engine.config);
    $('next-time').textContent = resting ? '现在，看看远处吧' : !enabled ? '随时可以继续' : closing ? `${clock(active.end)} 结束提醒` : active && engine.deadline ? `${clock(engine.deadline)} 提醒` : next ? `${new Date(next).toLocaleDateString('zh-CN', { month: 'numeric', day: 'numeric' })} ${clock(next)} 开始` : '选一天开始吧';
    if (resting) {
      $('rest-countdown').textContent = formatTime(engine.seconds(now));
      $('rest-progress').style.width = `${Math.min(100, engine.seconds(now) / engine.restDuration * 100)}%`;
      $('rest-dialog').querySelector('.rest-bottom-note').textContent = engine.config.sound ? '不用一直看着屏幕，到时间会播放提示音。' : '提示音已关闭，休息结束后提醒会自动关闭。';
    }
    if (dateKey(new Date(now)) !== lastDay) renderStats();
  }
  function tick(now = Date.now()) {
    const event = engine.tick(now);
    if (event === 'rest') openRest(true);
    if (event === 'completed') { closeRest(); persist(); sound(); renderStats(); toast('小假期结束啦，眼睛辛苦了！'); }
    render(now);
  }
  window.appTick = tick;
  const updateNotificationStatus = status => {
    const granted = status === 'granted';
    $('enable-notifications').textContent = granted ? '通知已开启 ✓' : status === 'denied' ? '在系统设置中开启 ↗' : '开启通知 ↗';
    $('enable-notifications').dataset.status = status;
    if (status === 'error') toast('暂时无法开启通知，请稍后重试。');
  };
  function selectGroup(id, value) {
    const buttons = $(id).querySelectorAll('button');
    const preset = [...buttons].some(b => b.dataset.value === String(value));
    buttons.forEach(b => { const selected = b.dataset.value === (preset ? String(value) : 'custom'); b.classList.toggle('selected', selected); b.setAttribute('aria-pressed', selected); });
    const field = id.startsWith('interval') ? 'interval' : 'duration';
    $(`custom-${field}-field`).hidden = preset; $(`custom-${field}`).disabled = preset; $(`custom-${field}`).value = value;
  }
  function syncForm() {
    const c = engine.config;
    selectGroup('interval-options', c.interval); selectGroup('duration-options', c.duration);
    $('start-time').value = c.start; $('end-time').value = c.end;
    $('weekday-options').querySelectorAll('button').forEach(b => { const selected = c.days.includes(Number(b.dataset.day)); b.classList.toggle('selected', selected); b.setAttribute('aria-pressed', selected); });
    $('sound-toggle').classList.toggle('on', c.sound); $('sound-toggle').setAttribute('aria-checked', c.sound);
    $('schedule-note').textContent = !c.days.length ? '还没选日期，自动提醒会先等一等。' : c.start === c.end ? '从所选日期的开始时间起，连续生效 24 小时。' : c.start > c.end ? '跨夜时段按开始当天的日期生效。' : '其他日期与时段不提醒。';
  }
  function saveForm() {
    if (!$('settings-form').reportValidity()) return;
    const selected = id => $(id).querySelector('button.selected').dataset.value;
    const interval = selected('interval-options'), duration = selected('duration-options');
    const value = {
      interval: interval === 'custom' ? Number($('custom-interval').value) : Number(interval),
      duration: duration === 'custom' ? Number($('custom-duration').value) : Number(duration),
      start: $('start-time').value, end: $('end-time').value,
      days: [...$('weekday-options').querySelectorAll('button.selected')].map(b => Number(b.dataset.day)), sound: $('sound-toggle').getAttribute('aria-checked') === 'true'
    };
    engine.update(value, Date.now()); syncForm(); persist(true); render(Date.now());
  }
  for (const id of ['interval-options', 'duration-options']) {
    $(id).addEventListener('click', event => {
      const button = event.target.closest('button'); if (!button) return;
      const field = id.startsWith('interval') ? 'interval' : 'duration';
      if (button.dataset.value === 'custom') {
        $(id).querySelectorAll('button').forEach(b => { b.classList.toggle('selected', b === button); b.setAttribute('aria-pressed', b === button); });
        $(`custom-${field}-field`).hidden = false; $(`custom-${field}`).disabled = false; $(`custom-${field}`).focus();
      } else { selectGroup(id, Number(button.dataset.value)); saveForm(); }
    });
  }
  $('settings-form').addEventListener('submit', event => { event.preventDefault(); saveForm(); });
  ['custom-interval', 'custom-duration', 'start-time', 'end-time'].forEach(id => $(id).addEventListener('change', saveForm));
  ['custom-interval', 'custom-duration'].forEach(id => { $(id).required = true; });
  $('weekday-options').addEventListener('click', event => { const button = event.target.closest('button'); if (!button) return; button.classList.toggle('selected'); button.setAttribute('aria-pressed', button.classList.contains('selected')); saveForm(); });
  $('select-weekdays').addEventListener('click', () => { $('weekday-options').querySelectorAll('button').forEach(b => { const selected = Number(b.dataset.day) >= 1 && Number(b.dataset.day) <= 5; b.classList.toggle('selected', selected); b.setAttribute('aria-pressed', selected); }); saveForm(); });
  $('sound-toggle').addEventListener('click', () => { $('sound-toggle').setAttribute('aria-checked', $('sound-toggle').getAttribute('aria-checked') !== 'true'); saveForm(); });
  $('start-rest').addEventListener('click', () => { engine.startRest(Date.now()); openRest(); });
  $('pause-timer').addEventListener('click', () => { engine.toggle(Date.now()); persist(); render(Date.now()); toast(engine.enabled ? '提醒继续啦，按自己的节奏来' : '提醒已暂停，随时可以继续'); });
  $('finish-rest').addEventListener('click', finishRest); $('close-rest').addEventListener('click', finishRest);
  $('rest-dialog').addEventListener('cancel', event => { event.preventDefault(); finishRest(); });
  $('snooze-rest').addEventListener('click', () => { engine.snooze(Date.now()); closeRest(); render(Date.now()); toast(engine.enabled && engine.active(Date.now()) ? '好，5 分钟后再提醒你' : '已延后，会在提醒开启且生效时继续计时'); });
  $('enable-notifications').addEventListener('click', async () => {
    if (!('Notification' in window)) { toast('当前浏览器不支持系统通知，页面内仍会提醒。'); return; }
    if (Notification.permission === 'denied') { toast('请在浏览器的网站设置中允许通知。'); return; }
    try { const status = await Notification.requestPermission(); updateNotificationStatus(status); toast(status === 'granted' ? '系统通知已开启' : '页面内的休息提醒会继续陪着你'); } catch { toast('系统通知暂时无法开启。'); }
  });
  function route() {
    const page = ['home', 'history', 'guide'].includes(location.hash.slice(1)) ? location.hash.slice(1) : 'home';
    ['home', 'history', 'guide'].forEach(name => { $(`${name}-page`).hidden = name !== page; });
    document.querySelectorAll('[data-page]').forEach(link => { const selected = link.dataset.page === page; link.classList.toggle('selected', selected); if (selected) link.setAttribute('aria-current', 'page'); else link.removeAttribute('aria-current'); });
    window.scrollTo(0, 0);
  }
  window.addEventListener('hashchange', route);
  window.addEventListener('focus', () => tick());
  document.addEventListener('visibilitychange', () => { if (!document.hidden) tick(); });
  syncForm(); renderStats(); render(Date.now()); route();
  setInterval(tick, 1000);
  if ('Notification' in window) updateNotificationStatus(Notification.permission);
})();
