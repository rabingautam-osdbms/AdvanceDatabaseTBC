/* ============================================================
   Step-by-step reveal for question slides.
   Loaded BEFORE deck.js, so the steps exist when Reveal starts.

   On a slide with a ❓ question, the question shows first. Each
   → (or click, or space) then shows the next piece in order:
   the query, its output, then "How it works". Answer slides show
   one answer at a time.

   Keys:  → / space  next step      ←  step back
          A          show every step on this slide
   Reading at home with everything shown:  index.html?steps=off
   ============================================================ */
(function () {
  'use strict';
  var q = window.location.search;
  if (/[?&]steps=off\b/.test(q) || /print-pdf/.test(q)) return;

  function has(el, c) { return el.classList && el.classList.contains(c); }

  /* What kind of block is this? Q question · C code · O output · H how-it-works · X extra (joins the step before) */
  function kind(el, prev) {
    if (has(el, 'qa')) return 'Q';
    if (has(el, 'alab')) return 'H';
    if (el.tagName === 'OL' && has(el, 'how')) return prev === 'H' ? 'H+' : 'H';
    if (has(el, 'sqlwin')) {
      if (has(el, 'res') || has(el, 'plan')) return 'O';
      if (has(el, 'term')) return (prev === 'C' || prev === 'O') ? 'O' : 'C';
      return 'C';
    }
    if (has(el, 'stepfig')) return 'F';       /* a picture: its own step */
    return 'X';
  }

  var BLOCK = '.qa, .sqlwin, .callout, table.ctab, .icard, p.cap, p.alab, ol.how, .nums2, .diff, .deci, .stepfig';

  function stepQuestionSlide(sec) {
    var blocks = Array.prototype.filter.call(sec.querySelectorAll(BLOCK), function (el) {
      var p = el.parentElement;
      while (p && p !== sec) { if (p.matches && p.matches(BLOCK)) return false; p = p.parentElement; }
      return true;
    });
    var step = -1, started = false, prev = null;
    blocks.forEach(function (el) {
      var k = kind(el, prev);
      if (!started) {                       /* everything up to and including the first question stays visible */
        if (k === 'Q') started = true;
        prev = k; return;
      }
      var same = (k === 'O' && prev === 'O') || k === 'H+' || (k === 'X' && step >= 0);
      if (k === 'X' && step < 0) { prev = k; return; }   /* extras before the first step stay visible */
      if (!same) step += 1;
      el.classList.add('fragment');
      el.setAttribute('data-fragment-index', String(step));
      prev = (k === 'H+') ? 'H' : (k === 'X' ? prev : k);
    });
  }

  function stepAnswerSlide(sec, cards) {
    cards.forEach(function (card, i) {
      Array.prototype.forEach.call(card.children, function (ch) {
        if (/^H[1-6]$/.test(ch.tagName)) return;          /* the question line stays */
        ch.classList.add('fragment');
        ch.setAttribute('data-fragment-index', String(i));
      });
    });
  }

  document.addEventListener('DOMContentLoaded', function () {
    document.documentElement.classList.add('has-steps');
    Array.prototype.forEach.call(document.querySelectorAll('.reveal .slides > section'), function (sec) {
      if (has(sec, 'nosteps') || sec.querySelector('.fragment')) return;
      var cards = sec.querySelectorAll('.ans');
      if (cards.length > 1) { stepAnswerSlide(sec, Array.prototype.slice.call(cards)); return; }
      if (sec.querySelector('.qa')) stepQuestionSlide(sec);
    });
  });

  if (window.Reveal && Reveal.on) {
    Reveal.on('ready', function () {
      Reveal.addKeyBinding({ keyCode: 65, key: 'A', description: 'Show every step on this slide' }, function () {
        while (Reveal.nextFragment()) { /* keep going */ }
      });
    });
  }
})();
