/* ============================================================
   MongoDB deck: games and widgets
   toggle (row <-> document) · flip cards · SQL-or-NoSQL game ·
   guess the count · poll · 24-hour chart
   ============================================================ */
(function () {
  'use strict';
  function $all(sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); }
  function stop(ev) { ev.stopPropagation(); }

  function countUp(el) {
    var to = parseFloat(el.dataset.to), t0 = null, dur = 1100;
    function step(ts) {
      if (t0 === null) t0 = ts;
      var p = Math.min(1, (ts - t0) / dur), e = 1 - Math.pow(1 - p, 3);
      el.textContent = Math.round(to * e).toLocaleString('en-US');
      if (p < 1) requestAnimationFrame(step);
    }
    requestAnimationFrame(step);
  }

  /* row <-> document toggle */
  function initToggle(root) {
    var btns = $all('.btns button', root), panes = $all('.pane', root);
    btns.forEach(function (b, i) {
      b.addEventListener('click', function (ev) {
        stop(ev);
        btns.forEach(function (x, k) { x.classList.toggle('on', k === i); });
        panes.forEach(function (x, k) { x.classList.toggle('on', k === i); });
      });
    });
  }

  /* flip cards */
  function initFlip(card) {
    card.addEventListener('click', function (ev) { stop(ev); card.classList.toggle('on'); });
  }

  /* SQL or NoSQL game */
  function initGame(root) {
    var items = $all('.it', root), right = 0, done = 0;
    var score = (root.closest('section') || root).querySelector('[data-sgscore]');
    items.forEach(function (it) {
      $all('.ch button', it).forEach(function (b) {
        b.addEventListener('click', function (ev) {
          stop(ev);
          if (it.dataset.done) return;
          it.dataset.done = '1'; done++;
          var ok = b.dataset.v === it.dataset.ans;
          if (ok) right++;
          b.classList.add('pick');
          it.classList.add(ok ? 'ok' : 'no');
          if (score) score.textContent = right + ' / ' + items.length + (done === items.length ? (right >= 7 ? '  🏆' : right >= 5 ? '  👏' : '  📚') : '');
        });
      });
    });
  }

  /* guess the count */
  function initGuess(gq) {
    var btn = gq.querySelector('button'), num = gq.querySelector('[data-to]');
    btn.addEventListener('click', function (ev) { stop(ev); gq.classList.add('done'); countUp(num); });
  }

  /* poll: click an option to add a vote, then reveal */
  function initPoll(root) {
    $all('.opts2 button', root).forEach(function (b) {
      var vt = document.createElement('span'); vt.className = 'vt'; b.appendChild(vt);
      var n = 0;
      b.addEventListener('click', function (ev) { stop(ev); n++; vt.textContent = '+' + n; });
    });
    var go = root.querySelector('.go-btn');
    go.addEventListener('click', function (ev) {
      stop(ev);
      root.classList.add('shown');
      $all('.opts2 button[data-win]', root).forEach(function (b) { b.classList.add('win'); });
      $all('.hbars', root).forEach(function (h) { h.classList.remove('go'); setTimeout(function () { h.classList.add('go'); }, 60); });
    });
  }

  function enter(slide) {
    if (!slide) return;
    $all('.cols24', slide).forEach(function (c) {
      c.classList.remove('go');
      setTimeout(function () { c.classList.add('go'); }, 150);
    });
  }

  function safely(fn, arg) { try { fn(arg); } catch (e) { if (window.console) console.error('Mongo widget failed:', e); } }

  document.addEventListener('DOMContentLoaded', function () {
    $all('.tgl').forEach(function (el) { safely(initToggle, el); });
    $all('.flip').forEach(function (el) { safely(initFlip, el); });
    $all('.sg').forEach(function (el) { safely(initGame, el); });
    $all('.guess .gq').forEach(function (el) { safely(initGuess, el); });
    $all('.poll').forEach(function (el) { safely(initPoll, el); });
    if (!window.Reveal) return;
    Reveal.on('ready', function (e) { enter(e.currentSlide); });
    Reveal.on('slidechanged', function (e) { enter(e.currentSlide); });
  });
})();

/* ============================================================
   Class 1 widgets: click a screenshot to enlarge it · JSON checker
   ============================================================ */
(function () {
  'use strict';
  function $all(sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); }

  /* screenshot zoom */
  var open = null;
  function close() { if (open) { open.remove(); open = null; } }
  function zoom(fig) {
    close();
    var src = fig.querySelector('.im'), img = src.querySelector('img');
    var ratio = (img.naturalWidth || 16) / (img.naturalHeight || 9);
    var box = src.cloneNode(true);
    box.style.width = Math.min(window.innerWidth * 0.94, window.innerHeight * 0.92 * ratio) + 'px';
    open = document.createElement('div');
    open.className = 'zoomer';
    open.appendChild(box);
    open.addEventListener('click', function (ev) { ev.stopPropagation(); close(); });
    document.body.appendChild(open);
  }
  document.addEventListener('keydown', function (ev) {
    if (!open) return;
    close();
    if (ev.key === 'Escape') { ev.stopPropagation(); ev.preventDefault(); }
  }, true);

  /* JSON checker: the browser's own JSON reader, with a friendly hint */
  var SAMPLES = {
    good: '{\n  "name": "Asha Rai",\n  "age": 21,\n  "skills": ["SQL", "Python"]\n}',
    b1: '{\n  "name": "Asha Rai"\n  "age": 21\n}',
    b2: "{\n  'name': 'Asha Rai',\n  'age': 21\n}",
    b3: '{\n  "name": "Asha Rai",\n  "skills": ["SQL", "Python",]\n}',
    b4: '{\n  name: "Asha Rai",\n  "active": True\n}'
  };
  function hint(t) {
    if (!t.trim()) return 'Type something first, or click an example.';
    if (/^\s*[\[{][\s\S]*'/.test(t) && /'\s*[:,}\]]/.test(t)) return 'Use "double quotes", not \'single quotes\'.';
    if (/,\s*[}\]]/.test(t)) return 'There is a comma before a closing bracket. Remove the last comma.';
    if (/[{,]\s*[A-Za-z_]\w*\s*:/.test(t)) return 'Every name on the left needs "double quotes".';
    if (/:\s*(True|False|None|NULL)\b/.test(t)) return 'Write true, false and null in small letters.';
    if (/("|\d|true|false|null|\]|\})\s*\n?\s*"[^"\n]*"\s*:/.test(t.replace(/,\s*/g, ',,'))) return 'A comma is missing between two lines.';
    var o = (t.match(/[{\[]/g) || []).length, c = (t.match(/[}\]]/g) || []).length;
    if (o !== c) return 'Count your brackets: every { needs a } and every [ needs a ].';
    return 'Look just before the place the message talks about.';
  }
  function initChecker(root) {
    var ta = root.querySelector('textarea'), msg = root.querySelector('.msg');
    function check() {
      var t = ta.value, ok = true, err = '', v;
      try { v = JSON.parse(t); } catch (e) { ok = false; err = e.message; }
      ta.className = msg.className = ok ? 'good' : 'bad';
      msg.classList.add('msg');
      msg.textContent = '';
      var h = document.createElement('b'), p = document.createElement('span');
      if (ok) {
        h.textContent = '✅ Correct JSON';
        var n = v && typeof v === 'object' ? Object.keys(v).length : 0;
        p.textContent = Array.isArray(v) ? 'A list with ' + n + ' item' + (n === 1 ? '' : 's') + '.'
          : v && typeof v === 'object' ? 'One object with ' + n + ' name' + (n === 1 ? '' : 's') + ': ' + Object.keys(v).join(', ') + '.' : 'One single value.';
        msg.appendChild(h); msg.appendChild(p);
      } else {
        h.textContent = '❌ Not correct yet';
        p.textContent = '💡 ' + hint(t);
        msg.appendChild(h); msg.appendChild(p);
        if (t.trim()) { var c = document.createElement('code'); c.textContent = err; msg.appendChild(document.createElement('br')); msg.appendChild(c); }
      }
    }
    ['keydown', 'keyup', 'keypress'].forEach(function (k) { ta.addEventListener(k, function (ev) { ev.stopPropagation(); }); });
    ta.addEventListener('input', check);
    $all('.sam button', root).forEach(function (b) {
      b.addEventListener('click', function (ev) {
        ev.stopPropagation();
        $all('.sam button', root).forEach(function (x) { x.classList.toggle('on', x === b); });
        ta.value = SAMPLES[b.dataset.s]; check();
      });
    });
    ta.value = SAMPLES.good; check();
  }

  document.addEventListener('DOMContentLoaded', function () {
    $all('.shot').forEach(function (f) { f.addEventListener('click', function (ev) { ev.stopPropagation(); zoom(f); }); });
    $all('.jck').forEach(initChecker);
  });
})();
