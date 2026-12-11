// Runs synchronously in <head>, before the page is painted.
//
// - Applies the theme saved by the toggle (localStorage, never a cookie),
//   so a reader who chose dark mode doesn't see a flash of light mode.
//   Without a saved choice, CSS follows prefers-color-scheme.
// - Marks the document as scripted, so CSS can enable script-only UI
//   (the collapsible sidebar) without hiding anything from no-JS readers.
//
// It lives in its own file, not inline, so the Content-Security-Policy can
// forbid inline scripts.
(function () {
  var root = document.documentElement;
  root.classList.add("js");
  try {
    var saved = window.localStorage.getItem("theme");
    if (saved === "light" || saved === "dark") root.dataset.theme = saved;
  } catch (_error) {
    // Storage can be unavailable (privacy modes); fall back to the system theme.
  }
})();
