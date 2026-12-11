// Reorderable lists in admin forms: the sidebar components on the Settings
// page and the saved sidebar and footer links.
//
// Progressive enhancement over server-rendered markup: without scripts
// each item has a numbered position field. This module hides those fields
// (they are still submitted), keeps them numbered 1..n in the order shown,
// and adds two ways to reorder:
//
// - dragging an item by its handle, with Pointer Events, so it works with
//   a mouse, a pen or touch (the HTML Drag and Drop API ignores touch);
// - the Move up / Move down buttons, operable by keyboard. Dragging is
//   never the only way (WCAG 2.2, 2.5.7 Dragging Movements).
//
// Markup contract:
// - a container [data-reorder], with data-reorder-status (id of the live
//   region that announces moves) and optionally data-reorder-hint (id of
//   a hint whose data-enhanced-hint replaces its text once enhanced);
// - items [data-reorder-item] with data-label (their name in announcements),
//   all siblings of one parent inside the container;
// - in each item: [data-position-field] wrapping the number input,
//   [data-drag-handle], and buttons [data-move="up"] / [data-move="down"],
//   the last three rendered `hidden`; optionally [data-reorder-number]
//   elements, set to the item's place (e.g. in a "Link 2" legend).

/**
 * Enhances every [data-reorder] container on the page.
 *
 * @param {ParentNode} root where to look (the document by default)
 * @returns {void}
 */
export function setUpReorder(root = document) {
  root.querySelectorAll("[data-reorder]").forEach(enhance);
}

/**
 * Turns one container into a reorderable list.
 *
 * @param {HTMLElement} list the [data-reorder] container
 * @returns {void}
 */
function enhance(list) {
  const all = items(list);
  if (all.length === 0) return;
  const status = document.getElementById(list.dataset.reorderStatus || "");
  const hint = document.getElementById(list.dataset.reorderHint || "");

  if (hint?.dataset.enhancedHint) hint.textContent = hint.dataset.enhancedHint;
  list.classList.add("is-enhanced");
  all.forEach((item) => {
    item.querySelector("[data-position-field]").hidden = true;
    item.querySelectorAll("[data-drag-handle], [data-move]").forEach((el) => (el.hidden = false));
  });
  sync(list);

  list.addEventListener("click", (event) => {
    const button = event.target.closest("[data-move]");
    if (!button) return;
    const item = button.closest("[data-reorder-item]");
    const up = button.dataset.move === "up";
    const all = items(list);
    const sibling = all[all.indexOf(item) + (up ? -1 : 1)];
    if (!sibling) return;

    if (up) sibling.before(item);
    else sibling.after(item);
    sync(list);
    announce(status, list, item);
    // The button can become disabled at the first or last place; disabled
    // buttons drop focus, so keep it on the item's other button instead.
    const next = button.disabled ? item.querySelector(`[data-move="${up ? "down" : "up"}"]`) : button;
    next.focus();
  });

  list.addEventListener("pointerdown", (event) => {
    const handle = event.target.closest("[data-drag-handle]");
    if (!handle || event.button !== 0) return;
    event.preventDefault();
    drag(list, handle.closest("[data-reorder-item]"), status);
  });
}

/**
 * Follows the pointer until it is released, moving the item live past the
 * item under the pointer: above that item's middle the dragged one goes
 * before it, below it goes after.
 *
 * @param {HTMLElement} list the [data-reorder] container
 * @param {HTMLElement} item the item being dragged
 * @param {HTMLElement|null} status the live region
 * @returns {void}
 */
function drag(list, item, status) {
  const start = items(list).indexOf(item);
  item.classList.add("is-dragging");

  // Listening on the document, not with pointer capture on the handle, so
  // a release outside the list still ends the drag.
  const move = (event) => {
    const target = items(list).find((other) => {
      if (other === item) return false;
      const box = other.getBoundingClientRect();
      return event.clientY >= box.top && event.clientY <= box.bottom;
    });
    if (!target) return;
    const box = target.getBoundingClientRect();
    if (event.clientY < box.top + box.height / 2) target.before(item);
    else target.after(item);
  };

  const end = () => {
    document.removeEventListener("pointermove", move);
    document.removeEventListener("pointerup", end);
    document.removeEventListener("pointercancel", end);
    item.classList.remove("is-dragging");
    sync(list);
    if (items(list).indexOf(item) !== start) announce(status, list, item);
  };

  document.addEventListener("pointermove", move);
  document.addEventListener("pointerup", end);
  document.addEventListener("pointercancel", end);
}

/**
 * Renumbers the (hidden) position fields and any [data-reorder-number] in
 * the order shown, and disables the first item's Move up and the last
 * item's Move down.
 *
 * @param {HTMLElement} list the [data-reorder] container
 * @returns {void}
 */
function sync(list) {
  const all = items(list);
  all.forEach((item, index) => {
    item.querySelector("[data-position-field] input").value = String(index + 1);
    item.querySelectorAll("[data-reorder-number]").forEach((el) => (el.textContent = String(index + 1)));
    item.querySelector('[data-move="up"]').disabled = index === 0;
    item.querySelector('[data-move="down"]').disabled = index === all.length - 1;
  });
}

/**
 * Says where an item now is, e.g. "Search moved to position 1 of 5."
 *
 * @param {HTMLElement|null} status the live region
 * @param {HTMLElement} list the [data-reorder] container
 * @param {HTMLElement} item the item that moved
 * @returns {void}
 */
function announce(status, list, item) {
  if (!status) return;
  const all = items(list);
  status.textContent = `${item.dataset.label} moved to position ${all.indexOf(item) + 1} of ${all.length}.`;
}

/**
 * @param {HTMLElement} list the [data-reorder] container
 * @returns {HTMLElement[]} its own items, in order (not those of a nested list)
 */
function items(list) {
  return Array.from(list.querySelectorAll("[data-reorder-item]")).filter(
    (item) => item.closest("[data-reorder]") === list,
  );
}
