// Browser preview only (npx vite, then /preview.html). Plays the Lua side: answers the NUI callbacks and sends sample
// messages. ?screen= picker | hint | long | prompt | toast   ?lang= any locale   ?shot=1 hides the links
(function () {
  var RES = 'dqrkuss_tape_lite';
  var SCREENS = ['picker', 'hint', 'long', 'prompt', 'toast'];
  var query = new URLSearchParams(location.search);
  var screen = query.get('screen') || 'picker';
  var lang = query.get('lang') || 'en';
  window.GetParentResourceName = function () { return RES; };

  var styles = [
    ['police', 'Police line', 'police_line'], ['crime', 'Crime scene', 'crime_scene'], ['caution', 'Caution', 'caution'],
  ].map(function (s) { return { name: s[0], label: s[1], image: '/' + s[2] + '.png' }; });
  var current = 'police';

  var send = function (action, data) { window.postMessage({ action: action, data: data, locale: lang }, '*'); };
  var showPicker = function () { send('picker', { current: current, styles: styles }); };
  var reply = function (name, body) {
    if (name === 'pick') { current = body.name; send('pickerClose'); setTimeout(showPicker, 400); }
    if (name === 'close') send('pickerClose');
    return { ok: true };
  };

  var realFetch = window.fetch.bind(window);
  window.fetch = function (url, opts) {
    url = String(url);
    if (url.indexOf('https://' + RES + '/') === 0) {
      var body = JSON.parse((opts && opts.body) || '{}');
      var answer = JSON.stringify(reply(url.slice(RES.length + 9), body));
      return Promise.resolve(new Response(answer, { headers: { 'Content-Type': 'application/json' } }));
    }
    return realFetch(url, opts);
  };

  window.addEventListener('load', function () {
    document.body.style.background = '#3b4148';
    setTimeout(function () {
      if (screen === 'picker') showPicker();
      if (screen === 'hint') send('hint', { anchored: true, aiming: true, length: 7.4, max: 25, tooLong: false, undo: true, style: 'Police line' });
      if (screen === 'long') send('hint', { anchored: true, aiming: true, length: 27.2, max: 25, tooLong: true, undo: true, style: 'Caution', worn: true });
      if (screen === 'prompt') send('prompt', { progress: 0.55 });
      if (screen === 'toast') {
        send('toast', { text: 'Tape taken down.', kind: 'success' });
        send('toast', { text: 'A piece can be at most 15 m long.', kind: 'error' });
      }
    }, 300);
    if (query.get('shot')) return;
    var bar = document.createElement('div');
    bar.style.cssText = 'position:fixed;left:8px;bottom:8px;z-index:9;display:flex;gap:6px;font:12px sans-serif';
    SCREENS.forEach(function (s) {
      var a = document.createElement('a');
      a.href = '?screen=' + s + '&lang=' + lang;
      a.textContent = s;
      a.style.cssText = 'color:#fff;background:#000a;padding:3px 7px;text-decoration:none';
      bar.appendChild(a);
    });
    document.body.appendChild(bar);
  });
})();
