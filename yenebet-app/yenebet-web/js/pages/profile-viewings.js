(function () {
  var P = parent;
  var d = document;
  var api = P.YB_API;
  var control = d.getElementById('pfCalendarControl');
  var calendarLabel = d.getElementById('pfCalendarLabel');
  var calendarHint = d.getElementById('pfCalendarHint');
  var empty = d.getElementById('pfUpcomingEmpty');
  var card = d.querySelector('.pf-view');
  var profileData = {};
  var enMonths = ['Meskerem', 'Tikimt', 'Hidar', 'Tahsas', 'Tir', 'Yekatit', 'Megabit', 'Miazia', 'Ginbot', 'Sene', 'Hamle', 'Nehase', 'Pagume'];
  var amMonths = ['መስከረም', 'ጥቅምት', 'ኅዳር', 'ታኅሣሥ', 'ጥር', 'የካቲት', 'መጋቢት', 'ሚያዝያ', 'ግንቦት', 'ሰኔ', 'ሐምሌ', 'ነሐሴ', 'ጳጉሜ'];

  function am() { return P.LANG === 'am'; }
  function tr(en, aa) { return am() ? aa : en; }
  function calPref() { return P.ybEC ? P.ybEC.pref() : 'gc'; }
  function zonedParts(value) {
    var date = new Date(value);
    if (isNaN(date.getTime())) return null;
    var parts = new Intl.DateTimeFormat('en-CA', {
      timeZone: 'Africa/Addis_Ababa', year: 'numeric', month: '2-digit', day: '2-digit',
      hour: '2-digit', minute: '2-digit', hourCycle: 'h23'
    }).formatToParts(date);
    var out = {};
    parts.forEach(function (part) { if (part.type !== 'literal') out[part.type] = Number(part.value); });
    return out;
  }
  function addisDate(value) {
    var p = zonedParts(value);
    return p ? new Date(p.year, p.month - 1, p.day) : null;
  }
  function scheduleIso(dateValue, timeValue) {
    var matchDate = /^(\d{4})-(\d{2})-(\d{2})$/.exec(dateValue || '');
    var matchTime = /^(\d{2}):(\d{2})$/.exec(timeValue || '');
    if (!matchDate || !matchTime) return null;
    return new Date(Date.UTC(+matchDate[1], +matchDate[2] - 1, +matchDate[3], +matchTime[1] - 3, +matchTime[2])).toISOString();
  }
  function dateLabel(value) {
    var date = addisDate(value);
    if (!date) return '';
    var weekday = date.toLocaleDateString(am() ? 'am-ET' : 'en-US', { weekday: 'long' });
    if (calPref() === 'ec' && P.ybEC) {
      var ec = P.ybEC.fromDate(date);
      return weekday + ', ' + ec.d + ' ' + (am() ? amMonths[ec.m - 1] : enMonths[ec.m - 1]) + (am() ? ' ' + ec.y + ' ዓ.ም.' : ' ' + ec.y + ' E.C.');
    }
    return date.toLocaleDateString(am() ? 'am-ET' : 'en-US', { day: 'numeric', month: 'long', year: 'numeric' });
  }
  function clock(value) {
    var p = zonedParts(value);
    if (!p) return '';
    var isDay = p.hour < 12;
    return (p.hour % 12 || 12) + ':' + ('0' + p.minute).slice(-2) + ' ' + (isDay ? 'AM (' + tr('day', 'ቀን') + ')' : 'PM (' + tr('night', 'ሌሊት') + ')');
  }
  function refreshCalendar() {
    if (calendarLabel) calendarLabel.textContent = calPref() === 'ec' ? tr('Ethiopian', 'ኢትዮጵያዊ') : tr('Gregorian', 'ግሪጎሪያን');
    if (calendarHint) calendarHint.textContent = tr('This setting applies to all dates, including viewings, contract end dates and rent due dates. You can change it here at any time.', 'የጉብኝት፣ የውል ማብቂያ እና የኪራይ ክፍያ ቀኖችን ጨምሮ በየኔቤት ውስጥ ያሉ ሁሉም ቀኖች ይህን ቀን አቆጣጠር ይከተላሉ። በማንኛውም ጊዜ እዚህ መቀየር ይችላሉ።');
  }
  if (control && P.ybEC) control.appendChild(P.ybEC.switcher(d));
  refreshCalendar();

  function saveCalendarPreference() {
    refreshCalendar();
    if (!api || !api.live) return;
    api.profilePut(Object.assign({}, profileData, { calendar: calPref() })).then(function (data) {
      profileData = data || profileData;
      loadViewings();
    }).catch(function (error) { if (P.ybNote) P.ybNote(error.message || 'Could not save calendar preference.'); });
  }
  P.addEventListener('yb:calendar-change', saveCalendarPreference);

  function renderViewing(item) {
    if (!item || !card) return;
    var date = addisDate(item.scheduledAt), parts = card.querySelector('.pf-date').children;
    var info = card.children[1], owner = (P.YB_USER || {}).role === 'Owner';
    if (!date) return;
    parts[0].textContent = date.toLocaleDateString(am() ? 'am-ET' : 'en-US', { weekday: 'short' }).toUpperCase();
    if (calPref() === 'ec' && P.ybEC) {
      var ec = P.ybEC.fromDate(date);
      parts[1].textContent = ec.d;
      parts[2].textContent = am() ? amMonths[ec.m - 1] : enMonths[ec.m - 1];
    } else {
      parts[1].textContent = date.getDate();
      parts[2].textContent = date.toLocaleDateString(am() ? 'am-ET' : 'en-US', { month: 'short' }).toUpperCase();
    }
    info.children[0].textContent = item.title || tr('Property viewing', 'የቤት ጉብኝት');
    info.children[1].textContent = (item.location || '') + ' · ' + dateLabel(item.scheduledAt) + ' · ' + clock(item.scheduledAt) + (owner && item.renterName ? ' · ' + tr('Requested by ', 'ቀጠሮውን የጠየቀው ') + item.renterName : '');
    card.hidden = false;
    if (empty) empty.hidden = true;
    var buttons = card.querySelectorAll('.pf-btns .btn');
    if (buttons[0]) { buttons[0].hidden = owner; buttons[0].textContent = tr('Reschedule', 'ቀጠሮን ቀይር'); buttons[0].onclick = function () { openReschedule(item); }; }
    if (buttons[1]) {
      buttons[1].hidden = owner;
      buttons[1].textContent = tr('Get directions', 'አቅጣጫ ያግኙ');
      buttons[1].onclick = function () { if (P.ybOpenGoogleMaps) P.ybOpenGoogleMaps(item.location || 'Addis Ababa'); };
    }
  }
  function loadViewings() {
    if (!api || !api.live) return;
    var owner = (P.YB_USER || {}).role === 'Owner';
    api.viewings(owner).then(function (items) {
      if (items.length) renderViewing(items[0]);
      else { if (card) card.hidden = true; if (empty) empty.hidden = false; }
    }).catch(function () {});
  }
  function openReschedule(item) {
    var overlay = d.createElement('div');
    overlay.setAttribute('role', 'dialog'); overlay.setAttribute('aria-modal', 'true');
    overlay.style.cssText = 'position:fixed;inset:0;z-index:99998;background:rgba(0,0,0,.55);display:grid;place-items:center;padding:16px';
    var panel = d.createElement('div');
    panel.style.cssText = 'width:min(460px,100%);max-height:92vh;overflow:auto;padding:22px;border-radius:18px;background:var(--bg,#101218);border:1px solid var(--bd);color:var(--tx);font-family:Manrope,system-ui,sans-serif';
    var heading = d.createElement('h2'); heading.textContent = tr('Reschedule viewing', 'ቀጠሮን እንደገና ያስይዙ'); heading.style.cssText = 'font-size:19px;margin:0 0 14px'; panel.appendChild(heading);
    var current = zonedParts(item.scheduledAt), date = d.createElement('input');
    date.type = 'date';
    var today = addisDate(Date.now());
    date.min = today.getFullYear() + '-' + ('0' + (today.getMonth() + 1)).slice(-2) + '-' + ('0' + today.getDate()).slice(-2);
    date.value = current.year + '-' + ('0' + current.month).slice(-2) + '-' + ('0' + current.day).slice(-2);
    date.style.cssText = 'width:100%;height:46px;padding:0 12px;border-radius:12px;border:1px solid var(--bd);background:var(--s2);color:var(--tx);font:inherit'; panel.appendChild(date);
    if (P.ybEC) P.ybEC.attach(date, { shared: true });
    var timeLabel = d.createElement('div'); timeLabel.textContent = tr('New time (Addis Ababa)', 'አዲስ ሰዓት (አዲስ አበባ)'); timeLabel.style.cssText = 'font-weight:700;font-size:13px;margin:14px 0 6px'; panel.appendChild(timeLabel);
    var timeRow = d.createElement('div'); timeRow.style.cssText = 'display:flex;align-items:center;gap:8px';
    var hour = d.createElement('select'), minute = d.createElement('select'), period = d.createElement('select');
    function option(select, value, label) { var o = d.createElement('option'); o.value = value; o.textContent = label; select.appendChild(o); }
    for (var h = 1; h <= 12; h++) option(hour, String(h), String(h));
    [0, 15, 30, 45].forEach(function (m) { option(minute, ('0' + m).slice(-2), (m < 10 ? '0' : '') + m); });
    option(period, 'AM', tr('AM · daytime', 'ጠዋት / ቀን')); option(period, 'PM', tr('PM · nighttime', 'ከሰዓት / ሌሊት'));
    [hour, minute, period].forEach(function (select) { select.style.cssText = 'height:46px;min-width:72px;padding:0 10px;border-radius:12px;border:1px solid var(--bd);background:var(--s2);color:var(--tx);font:600 14px Manrope,system-ui,sans-serif'; timeRow.appendChild(select); });
    hour.value = String(current.hour % 12 || 12); minute.value = ('0' + current.minute).slice(-2); period.value = current.hour < 12 ? 'AM' : 'PM';
    function time24() { var h24 = Number(hour.value) % 12 + (period.value === 'PM' ? 12 : 0); return ('0' + h24).slice(-2) + ':' + minute.value; }
    [hour, minute, period].forEach(function (select) { select.addEventListener('change', updatePreview); });
    panel.appendChild(timeRow);
    var preview = d.createElement('div'); preview.style.cssText = 'font-size:13px;color:var(--mu);margin:8px 0 14px';
    function updatePreview() { var iso = scheduleIso(date.value, time24()); preview.textContent = iso ? dateLabel(iso) + ' · ' + clock(iso) : ''; }
    date.addEventListener('change', updatePreview); updatePreview(); panel.appendChild(preview);
    var label = d.createElement('label'); label.style.cssText = 'display:flex;align-items:flex-start;gap:10px;font-size:14px;line-height:1.4;margin:12px 0 18px';
    var notify = d.createElement('input'); notify.type = 'checkbox'; notify.checked = true; notify.style.cssText = 'margin-top:3px;accent-color:var(--ac)';
    var notifyText = d.createElement('span'); notifyText.textContent = tr('Notify the owner about this change', 'ስለዚህ ለውጥ ለባለቤቱ ያሳውቁ'); label.appendChild(notify); label.appendChild(notifyText); panel.appendChild(label);
    var error = d.createElement('div'); error.setAttribute('role', 'alert'); error.style.cssText = 'color:#c0392b;font-size:13px;min-height:18px;margin-bottom:8px'; panel.appendChild(error);
    var actions = d.createElement('div'); actions.style.cssText = 'display:flex;justify-content:flex-end;gap:10px';
    function action(text, click, primary) { var b = d.createElement('button'); b.type = 'button'; b.textContent = text; b.style.cssText = 'min-height:44px;padding:0 16px;border-radius:12px;border:1px solid var(--bd);background:' + (primary ? 'var(--ac)' : 'transparent') + ';color:var(--tx);font:700 14px Manrope,system-ui,sans-serif'; b.onclick = click; return b; }
    actions.appendChild(action(tr('Cancel', 'ይቅር'), function () { overlay.remove(); }, false));
    actions.appendChild(action(tr('Save new time', 'አዲሱን ሰዓት አስቀምጥ'), function () {
      var scheduledAt = scheduleIso(date.value, time24());
      if (!scheduledAt) { error.textContent = tr('Choose both a date and a time.', 'ቀንና ሰዓት ይምረጡ።'); return; }
      if (Date.parse(scheduledAt) <= Date.now()) { error.textContent = tr('Choose a future date and time.', 'ወደፊት ያለ ቀንና ሰዓት ይምረጡ።'); return; }
      var save = actions.querySelectorAll('button')[1]; save.disabled = true;
      api.viewingReschedule(item.id, scheduledAt, notify.checked).then(function () {
        overlay.remove(); loadViewings(); if (P.ybNote) P.ybNote(tr('Viewing updated.', 'ቀጠሮው ተዘምኗል።'), 'ok');
      }).catch(function (e) { save.disabled = false; error.textContent = e.message || tr('Could not update the viewing.', 'ቀጠሮውን ማዘመን አልተቻለም።'); });
    }, true));
    panel.appendChild(actions); overlay.appendChild(panel);
    overlay.addEventListener('click', function (event) { if (event.target === overlay) overlay.remove(); });
    d.body.appendChild(overlay);
  }
  if (api && api.live) api.profileGet().then(function (data) {
    profileData = data || {};
    if (profileData.calendar && P.ybEC) P.ybEC.setPref(profileData.calendar, true);
    refreshCalendar(); loadViewings();
  }).catch(loadViewings);
  try { P.addEventListener('yb:language', function () { refreshCalendar(); loadViewings(); }); } catch (e) {}
  var tgStatus=d.getElementById('pfTelegramStatus'),tgConnect=d.getElementById('pfTelegramConnect'),tgDisconnect=d.getElementById('pfTelegramDisconnect'),tgLink=d.getElementById('pfTelegramLink'),emailBox=d.getElementById('pfEmailVerify');
  if(api&&api.live&&tgStatus){
    api.telegramStatus().then(function(s){tgStatus.textContent=s.connected?'Connected':'Not connected';tgConnect.hidden=!!s.connected;tgDisconnect.hidden=!s.connected;}).catch(function(){tgStatus.textContent='Status unavailable';});
    var tgPoll=0,tgChallenge='';
    tgConnect.addEventListener('click',function(){tgConnect.disabled=true;api.telegramLinkStart().then(function(r){tgConnect.disabled=false;tgChallenge=r.id;tgLink.innerHTML='Open the bot and press Start: <a href="'+r.url+'" target="_blank" rel="noopener">Open Telegram</a>. This page will confirm the link.';clearInterval(tgPoll);tgPoll=setInterval(function(){api.telegramLinkStatus(tgChallenge).then(function(s){if(s.verified){clearInterval(tgPoll);tgLink.textContent='Telegram is connected to your account.';tgStatus.textContent='Connected';tgConnect.hidden=true;tgDisconnect.hidden=false;}}).catch(function(e){if(e.status===410){clearInterval(tgPoll);tgLink.textContent='This link expired. Create a new one to try again.';}});},10000);},function(e){tgConnect.disabled=false;P.ybNote(e.message||'Telegram linking is temporarily unavailable. Please try again later.');});});
    tgDisconnect.addEventListener('click',function(){tgDisconnect.disabled=true;api.telegramDisconnect().then(function(){tgDisconnect.disabled=false;clearInterval(tgPoll);tgLink.textContent='Telegram has been disconnected.';tgStatus.textContent='Not connected';tgConnect.hidden=false;tgDisconnect.hidden=true;},function(e){tgDisconnect.disabled=false;P.ybNote(e.message||'Could not disconnect Telegram. Please try again.');});});
    api.me().then(function(u){if(u.emailVerified===false)emailBox.hidden=false;});
    d.getElementById('pfEmailSend').addEventListener('click',function(){var b=this;b.disabled=true;api.emailVerificationSend().then(function(r){b.disabled=false;d.getElementById('pfEmailVerifyStatus').textContent=r.verified?'Your email is verified.':'A verification code has been sent to your email. It expires in 10 minutes.';},function(e){b.disabled=false;d.getElementById('pfEmailVerifyStatus').textContent=e.message||"We can't send a code right now. Please try again later.";});});
    d.getElementById('pfEmailCheck').addEventListener('click',function(){var b=this,code=d.getElementById('pfEmailCode').value.replace(/\D/g,'');if(code.length!==6){d.getElementById('pfEmailVerifyStatus').textContent='Enter the 6-digit code from your email.';return;}b.disabled=true;api.emailVerificationCheck(code).then(function(){b.disabled=false;emailBox.hidden=true;P.ybNote('Your email is verified. Email recovery is now available.');},function(e){b.disabled=false;d.getElementById('pfEmailVerifyStatus').textContent=e.message||'That code could not be verified. Please try again.';});});
  }
})();
