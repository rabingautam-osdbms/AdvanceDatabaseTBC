/* ============================================================
   Advanced Databases — Day 1 interactions
   Runs after deck.js (which boots Reveal). Adds:
   footer part label · count-up numbers · animated bars ·
   copy buttons on SQL · index-race widget · vector-map widget ·
   quiz
   ============================================================ */
(function () {
  'use strict';

  function $(sel, root) { return (root || document).querySelector(sel); }
  function $all(sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); }

  /* ---------- footer: name of the part we are in ---------- */
  function partLabel(slide) {
    var all = $all('.reveal .slides > section');
    for (var i = all.indexOf(slide); i >= 0; i--) {
      if (all[i].dataset.label) return all[i].dataset.label;
    }
    return '';
  }
  function updateFooter(slide) {
    var el = $('.reveal footer .f-part');
    if (el && slide) el.textContent = partLabel(slide);
  }

  /* ---------- count-up numbers: <span data-to="251.1" data-dec="1"> ---------- */
  function countUp(el) {
    var to = parseFloat(el.dataset.to), dec = parseInt(el.dataset.dec || '0', 10);
    var t0 = null, dur = 1300;
    function fmt(v) { return v.toLocaleString('en-US', { minimumFractionDigits: dec, maximumFractionDigits: dec }); }
    function step(ts) {
      if (t0 === null) t0 = ts;
      var p = Math.min(1, (ts - t0) / dur), e = 1 - Math.pow(1 - p, 3);
      el.textContent = fmt(to * e);
      if (p < 1) requestAnimationFrame(step);
    }
    requestAnimationFrame(step);
  }

  /* ---------- run per-slide effects when a slide becomes current ---------- */
  function enter(slide) {
    if (!slide) return;
    updateFooter(slide);
    $all('[data-to]', slide).forEach(countUp);
    $all('.hbars', slide).forEach(function (b) {
      b.classList.remove('go');
      setTimeout(function () { b.classList.add('go'); }, 120);
    });
  }

  /* ---------- copy buttons on code ---------- */
  function addCopyButtons() {
    $all('.sqlwin, pre.codeblock').forEach(function (box) {
      var code = $('code', box);
      if (!code) return;
      var btn = document.createElement('button');
      btn.className = 'copy-btn';
      btn.type = 'button';
      btn.textContent = 'Copy';
      btn.addEventListener('click', function (ev) {
        ev.stopPropagation();
        var text = code.innerText;
        var done = function () {
          btn.textContent = 'Copied ✓'; btn.classList.add('done');
          setTimeout(function () { btn.textContent = 'Copy'; btn.classList.remove('done'); }, 1400);
        };
        if (navigator.clipboard && window.isSecureContext) {
          navigator.clipboard.writeText(text).then(done, function () { legacyCopy(text); done(); });
        } else { legacyCopy(text); done(); }
      });
      (box.tagName === 'PRE' ? box : box).appendChild(btn);
    });
  }
  function legacyCopy(text) {
    var ta = document.createElement('textarea');
    ta.value = text; ta.style.position = 'fixed'; ta.style.opacity = '0';
    document.body.appendChild(ta); ta.select();
    try { document.execCommand('copy'); } catch (e) { /* ignore */ }
    document.body.removeChild(ta);
  }

  /* ============================================================
     WIDGET · index race (full scan vs B+tree)
     ============================================================ */
  function initRace(root) {
    var N = 100, TARGET = 72;              // row 73 of 100
    var cells = $('.cells', root);
    for (var i = 0; i < N; i++) cells.appendChild(document.createElement('i'));
    var cs = cells.children;
    var scanN = $('[data-scan-n]', root), idxN = $('[data-idx-n]', root), note = $('[data-idx-note]', root);
    var timers = [];

    function stop() { timers.forEach(clearTimeout); timers = []; }
    function reset() {
      stop();
      for (var i = 0; i < N; i++) cs[i].className = '';
      scanN.textContent = '0'; idxN.textContent = '0'; note.textContent = '';
      $all('.btree .on, .btree .hit', root).forEach(function (e) { e.classList.remove('on', 'hit'); });
    }
    function scan() {
      reset();
      for (var i = 0; i <= TARGET; i++) {
        (function (k) {
          timers.push(setTimeout(function () {
            cs[k].className = (k === TARGET) ? 'found' : 'seen';
            scanN.textContent = String(k + 1);
          }, k * 55));
        })(i);
      }
    }
    function index() {
      reset();
      var seq = [
        ['#bt-root', 'on', 1], ['#bt-l1', 'on'], ['#bt-mid', 'on', 2],
        ['#bt-l2', 'on'], ['#bt-leaf', 'hit', 3]
      ];
      seq.forEach(function (s, k) {
        timers.push(setTimeout(function () {
          var el = $(s[0], root);
          if (el) el.classList.add(s[1]);
          if (s[2]) idxN.textContent = String(s[2]);
          if (k === seq.length - 1) note.textContent = 'row 73 found ✓';
        }, 300 + k * 380));
      });
    }
    $('[data-act="scan"]', root).addEventListener('click', scan);
    $('[data-act="index"]', root).addEventListener('click', index);
    $('[data-act="reset"]', root).addEventListener('click', reset);
  }

  /* ============================================================
     WIDGET · vector map (toy embeddings, cosine similarity)
     vectors = [food, ride, money, study]
     ============================================================ */
  var WORDS = [
    { w: 'momo',        v: [0.90, 0.10, 0.15, 0.05], x: 92,  y: 72,  c: 0 },
    { w: 'chowmein',    v: [0.78, 0.30, 0.12, 0.10], x: 188, y: 60,  c: 0 },
    { w: 'dal bhat',    v: [0.92, 0.05, 0.05, 0.30], x: 108, y: 128, c: 0 },
    { w: 'sel roti',    v: [0.68, 0.05, 0.45, 0.10], x: 200, y: 118, c: 0 },
    { w: 'Pathao bike', v: [0.10, 0.88, 0.38, 0.05], x: 352, y: 66,  c: 1 },
    { w: 'taxi',        v: [0.08, 0.95, 0.20, 0.10], x: 470, y: 58,  c: 1 },
    { w: 'micro bus',   v: [0.12, 0.82, 0.05, 0.35], x: 372, y: 126, c: 1 },
    { w: 'airport',     v: [0.25, 0.70, 0.12, 0.18], x: 474, y: 116, c: 1 },
    { w: 'Khalti',      v: [0.15, 0.32, 0.90, 0.10], x: 360, y: 242, c: 2 },
    { w: 'eSewa',       v: [0.10, 0.10, 0.95, 0.15], x: 470, y: 236, c: 2 },
    { w: 'bank loan',   v: [0.05, 0.05, 0.82, 0.42], x: 380, y: 302, c: 2 },
    { w: 'salary',      v: [0.22, 0.10, 0.80, 0.30], x: 482, y: 294, c: 2 },
    { w: 'SQL',         v: [0.05, 0.05, 0.10, 0.95], x: 92,  y: 242, c: 3 },
    { w: 'MySQL',       v: [0.05, 0.05, 0.22, 0.92], x: 190, y: 236, c: 3 },
    { w: 'exam',        v: [0.18, 0.10, 0.05, 0.85], x: 104, y: 302, c: 3 },
    { w: 'library',     v: [0.12, 0.22, 0.05, 0.80], x: 200, y: 294, c: 3 }
  ];
  var CLUSTER = [
    { name: 'FOOD',  color: '#d97706', lx: 30,  ly: 26 },
    { name: 'RIDES', color: '#ec4899', lx: 470, ly: 26 },
    { name: 'MONEY', color: '#8b5cf6', lx: 466, ly: 340 },
    { name: 'STUDY', color: '#0891b2', lx: 30,  ly: 340 }
  ];
  var QUERIES = [
    { q: "I'm hungry 🍽",             v: [0.88, 0.18, 0.12, 0.22], x: 160, y: 168 },
    { q: 'Need a lift to the airport ✈️', v: [0.18, 0.85, 0.15, 0.20], x: 430, y: 172 },
    { q: 'Send money to mom 💸',      v: [0.10, 0.20, 0.90, 0.25], x: 430, y: 196 },
    { q: 'Revise for the DB exam 📚', v: [0.20, 0.10, 0.10, 0.90], x: 160, y: 196 },
    { q: 'Pay for my bike ride 🛵💸', v: [0.05, 0.70, 0.70, 0.05], x: 300, y: 184 }
  ];
  function cos(a, b) {
    var d = 0, na = 0, nb = 0;
    for (var i = 0; i < a.length; i++) { d += a[i] * b[i]; na += a[i] * a[i]; nb += b[i] * b[i]; }
    return d / (Math.sqrt(na) * Math.sqrt(nb));
  }
  function svgEl(tag, attrs, text) {
    var e = document.createElementNS('http://www.w3.org/2000/svg', tag);
    for (var k in attrs) e.setAttribute(k, attrs[k]);
    if (text != null) e.textContent = text;
    return e;
  }
  function initVmap(root) {
    var svg = $('svg', root), chips = $('.qchips', root), out = $('.vout', root);
    var gGrid = svgEl('g', {}), gLinks = svgEl('g', {}), gDots = svgEl('g', {}), gQ = svgEl('g', {});
    for (var gx = 40; gx < 560; gx += 40) gGrid.appendChild(svgEl('line', { x1: gx, y1: 0, x2: gx, y2: 360, 'class': 'grid-l' }));
    for (var gy = 40; gy < 360; gy += 40) gGrid.appendChild(svgEl('line', { x1: 0, y1: gy, x2: 560, y2: gy, 'class': 'grid-l' }));
    svg.appendChild(gGrid);
    CLUSTER.forEach(function (c) { svg.appendChild(svgEl('text', { x: c.lx, y: c.ly, 'class': 'cl' }, c.name)); });
    svg.appendChild(gLinks);
    var labels = [];
    WORDS.forEach(function (d) {
      gDots.appendChild(svgEl('circle', { cx: d.x, cy: d.y, r: 6.5, fill: CLUSTER[d.c].color, 'class': 'dot' }));
      var t = svgEl('text', { x: d.x + 11, y: d.y + 4.5, 'class': 'wl' }, d.w);
      labels.push(t); gDots.appendChild(t);
    });
    svg.appendChild(gDots); svg.appendChild(gQ);

    function run(qi) {
      var Q = QUERIES[qi];
      $all('button', chips).forEach(function (b, i) { b.classList.toggle('on', i === qi); });
      while (gLinks.firstChild) gLinks.removeChild(gLinks.firstChild);
      while (gQ.firstChild) gQ.removeChild(gQ.firstChild);
      labels.forEach(function (t) { t.classList.remove('top'); });
      var ranked = WORDS.map(function (d, i) { return { i: i, s: cos(Q.v, d.v) }; })
                        .sort(function (a, b) { return b.s - a.s; }).slice(0, 3);
      ranked.forEach(function (r) {
        var d = WORDS[r.i];
        gLinks.appendChild(svgEl('line', { x1: Q.x, y1: Q.y, x2: d.x, y2: d.y, 'class': 'lk' }));
        labels[r.i].classList.add('top');
        gLinks.appendChild(svgEl('text', { x: d.x + 11, y: d.y + 19, 'class': 'sim' }, r.s.toFixed(2)));
      });
      var star = 'M0,-11 L3,-3 L11,-3 L4.5,2 L7,10 L0,5 L-7,10 L-4.5,2 L-11,-3 L-3,-3 Z';
      gQ.appendChild(svgEl('path', { d: star, transform: 'translate(' + Q.x + ',' + Q.y + ')', 'class': 'q' }));
      // keyword search: does any query word (3+ letters) appear inside a stored word?
      var toks = Q.q.toLowerCase().replace(/[^a-z\s]/g, ' ').split(/\s+/).filter(function (t) { return t.length >= 3 && ['the', 'for', 'need', 'send'].indexOf(t) < 0; });
      var kw = WORDS.filter(function (d) { return toks.some(function (t) { return d.w.toLowerCase().indexOf(t) >= 0; }); });
      out.innerHTML =
        '<span class="kw">Keyword search · LIKE ' + (toks.length ? toks.map(function (t) { return '\'%' + t + '%\''; }).join(' OR ') : '—') + ' → ' +
        (kw.length ? kw.map(function (d) { return d.w; }).join(', ') : '0 rows 😶') + '</span><br>' +
        '<span class="vs">Vector search · top-3 by cosine → ' +
        ranked.map(function (r) { return WORDS[r.i].w + ' ' + r.s.toFixed(2); }).join(' · ') + '</span>';
    }
    QUERIES.forEach(function (Q, i) {
      var b = document.createElement('button');
      b.type = 'button'; b.textContent = Q.q;
      b.addEventListener('click', function () { run(i); });
      chips.appendChild(b);
    });
  }

  /* ============================================================
     WIDGET · quiz
     ============================================================ */
  function initQuiz(root) {
    var cards = $all('.qcard', root), dots = $('.qdots', root);
    var score = $('[data-score]', root.closest('section') || root) || document.createElement('b');
    var cur = 0, right = 0;
    cards.forEach(function () { dots.appendChild(document.createElement('i')); });
    function show(i) {
      cur = Math.max(0, Math.min(cards.length - 1, i));
      cards.forEach(function (c, k) { c.classList.toggle('on', k === cur); });
      $all('i', dots).forEach(function (d, k) { d.classList.toggle('on', k === cur && !d.classList.contains('ok') && !d.classList.contains('no')); });
    }
    cards.forEach(function (card, k) {
      var ans = parseInt(card.dataset.answer, 10), why = $('.why', card);
      $all('.opts button', card).forEach(function (btn, j) {
        btn.addEventListener('click', function () {
          if (card.dataset.done) return;
          card.dataset.done = '1';
          var ok = (j === ans);
          btn.classList.add(ok ? 'right' : 'wrong');
          $all('.opts button', card)[ans].classList.add('right');
          if (ok) right++;
          var dot = $all('i', dots)[k];
          dot.classList.remove('on'); dot.classList.add(ok ? 'ok' : 'no');
          why.style.visibility = 'visible';
          score.textContent = right + ' / ' + cards.length;
        });
      });
    });
    $('[data-q="prev"]', root).addEventListener('click', function () { show(cur - 1); });
    $('[data-q="next"]', root).addEventListener('click', function () { show(cur + 1); });
    show(0);
  }

  /* ---------- boot ---------- */
  // one broken widget must never stop the others (or the Reveal hooks below)
  function safely(fn, arg) {
    try { fn(arg); } catch (e) { if (window.console) console.error('Day 1 widget failed:', e); }
  }

  document.addEventListener('DOMContentLoaded', function () {
    safely(addCopyButtons);
    $all('[data-widget="race"]').forEach(function (el) { safely(initRace, el); });
    $all('[data-widget="vmap"]').forEach(function (el) { safely(initVmap, el); });
    $all('[data-widget="quiz"]').forEach(function (el) { safely(initQuiz, el); });

    if (!window.Reveal) return;
    Reveal.on('ready', function (e) { enter(e.currentSlide); });
    if (Reveal.isReady && Reveal.isReady()) enter(Reveal.getCurrentSlide());
    Reveal.on('slidechanged', function (e) { enter(e.currentSlide); });
  });
})();
