// The post editor's plain text fields: growing with their text, counting
// characters left, and keeping one-line fields on one line.
//
// Progressive enhancement: without scripts these are ordinary text areas
// (the server enforces maxlength and the counter shows the count as
// rendered). Markup contract (admin/posts/_*_field):
//
// - textarea[data-autogrow]: its height follows its content;
// - textarea[data-single-line]: Enter, and line breaks typed or pasted,
//   become spaces (the lead is one paragraph, but wraps on screen);
// - .char-counter[data-counter-for=<textarea id>][data-max]: "N characters
//   left", marked .is-low near the limit. It is linked to the textarea by
//   aria-describedby (read on focus); a hidden live region announces the
//   count only near the limit, so screen readers aren't told every key.

/** Characters left from which the counter is highlighted and announced. */
const LOW = 20;

/**
 * Enhances the text fields under `root`.
 *
 * @param {ParentNode} root where to look (the document by default)
 * @returns {void}
 */
export function setUpTextFields(root = document) {
  root.querySelectorAll("textarea[data-autogrow]").forEach(autogrow);
  root.querySelectorAll("textarea[data-single-line]").forEach(singleLine);
  root.querySelectorAll(".char-counter[data-counter-for]").forEach(counter);
}

/**
 * Keeps a textarea as tall as its text. Re-measures on input and when the
 * field becomes visible again (e.g. back on the body's Edit tab).
 *
 * @param {HTMLTextAreaElement} area
 * @returns {void}
 */
export function autogrow(area) {
  const fit = () => {
    if (!area.offsetParent) return; // hidden: nothing to measure
    // Shrink first, so the height can also go down when text is deleted;
    // CSS min-height keeps the starting size.
    area.style.height = "auto";
    area.style.height = `${area.scrollHeight}px`;
  };
  area.addEventListener("input", fit);
  new ResizeObserver(fit).observe(area.parentElement);
  fit();
}

/**
 * @param {HTMLTextAreaElement} area
 * @returns {void}
 */
function singleLine(area) {
  area.addEventListener("keydown", (event) => {
    if (event.key !== "Enter") return;
    event.preventDefault();
    area.setRangeText(" ", area.selectionStart, area.selectionEnd, "end");
    area.dispatchEvent(new Event("input", { bubbles: true }));
  });
  area.addEventListener("input", () => {
    if (!/[\r\n]/.test(area.value)) return;
    const caret = area.selectionStart;
    const before = area.value.length;
    area.value = area.value.replace(/\r\n|[\r\n]/g, " ");
    const shift = before - area.value.length; // \r\n pairs became one space
    area.setSelectionRange(caret - shift, caret - shift);
  });
}

/**
 * @param {HTMLElement} output the .char-counter element
 * @returns {void}
 */
function counter(output) {
  const area = document.getElementById(output.dataset.counterFor);
  const max = Number(output.dataset.max);
  if (!area || !max) return;

  output.id ||= `${area.id}-counter`;
  const described = (area.getAttribute("aria-describedby") || "").split(" ").filter(Boolean);
  if (!described.includes(output.id)) area.setAttribute("aria-describedby", [...described, output.id].join(" "));

  const live = document.createElement("span");
  live.className = "sr-only";
  live.setAttribute("aria-live", "polite");
  output.after(live);

  let announced = null;
  const update = () => {
    const left = max - area.value.length;
    const text = `${left} ${left === 1 ? "character" : "characters"} left`;
    output.textContent = text;
    output.classList.toggle("is-low", left <= LOW);
    // Announce near the limit, and only at a few steps, not every key.
    if (left <= LOW && left !== announced && (left % 5 === 0 || left === 0)) {
      live.textContent = text;
      announced = left;
    }
  };
  area.addEventListener("input", update);
  update();
}
