/* Shared deck initialiser: highlight SQL + boot Reveal with house config */
document.addEventListener('DOMContentLoaded', function () {
  if (window.hljs) {
    hljs.highlightAll();
  }
  Reveal.initialize({
    width: 1280,
    height: 800,
    margin: 0.035,
    hash: true,
    center: true,
    transition: 'slide',
    transitionSpeed: 'default',
    backgroundTransition: 'fade',
    progress: true,
    slideNumber: 'c/t',
    controls: true,
    pdfSeparateFragments: false
  });
});
