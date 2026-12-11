// Reorderable sidebar components on the admin Settings page.
//
// Progressive enhancement over the server-rendered table
// (app/templates/admin/settings/show.html.erb): without scripts each row
// has a numbered position field. This module hides those fields (they are
// still submitted), keeps them numbered 1..n in the order shown, and adds
// two ways to reorder:
//
// - dragging a row by its handle, with Pointer Events, so it works with a
//   mouse, a pen or touch (the HTML Drag and Drop API ignores touch);
// - the Move up / Move down buttons, operable by keyboard. Dragging is
//   never the only way (WCAG 2.2, 2.5.7 Dragging Movements).
//
// Every move is announced in the #sidebar-order-status live region.

/**
 * Enhances every [data-sidebar-order] table on the page.
 *
 * @param {ParentNode} root where to look (the document by default)
 * @returns {void}
 */
export function setUpSidebarOrder(root = document) {
  root.querySelectorAll("[data-sidebar-order]").forEach(enhance);
}

/**
 * Turns one table into a reorderable list.
 *
 * @param {HTMLTableElement} table the table whose tbody rows are reordered
 * @returns {void}
 */
function enhance(table) {
  const body = table.tBodies[0];
  const status = document.getElementById("sidebar-order-status");
  const hint = document.getElementById(table.getAttribute("aria-describedby") || "");
  if (!body) return;

  if (hint?.dataset.enhancedHint) hint.textContent = hint.dataset.enhancedHint;
  table.classList.add("is-enhanced");
  rows(body).forEach((row) => {
    row.querySelector("[data-position-field]").hidden = true;
    row.querySelectorAll("[data-drag-handle], [data-move]").forEach((el) => (el.hidden = false));
  });
  sync(body);

  body.addEventListener("click", (event) => {
    const button = event.target.closest("[data-move]");
    if (!button) return;
    const row = button.closest("[data-sidebar-row]");
    const up = button.dataset.move === "up";
    const sibling = up ? row.previousElementSibling : row.nextElementSibling;
    if (!sibling) return;

    if (up) sibling.before(row);
    else sibling.after(row);
    sync(body);
    announce(status, body, row);
    // The button can become disabled at the first or last place; disabled
    // buttons drop focus, so keep it on the row's other button instead.
    const next = button.disabled ? row.querySelector(`[data-move="${up ? "down" : "up"}"]`) : button;
    next.focus();
  });

  body.addEventListener("pointerdown", (event) => {
    const handle = event.target.closest("[data-drag-handle]");
    if (!handle || event.button !== 0) return;
    event.preventDefault();
    drag(body, handle.closest("[data-sidebar-row]"), status);
  });
}

/**
 * Follows the pointer until it is released, moving the row live past the
 * row under the pointer: above a row's middle the dragged row goes before
 * it, below it goes after.
 *
 * @param {HTMLTableSectionElement} body the rows' tbody
 * @param {HTMLTableRowElement} row the row being dragged
 * @param {HTMLElement|null} status the live region
 * @returns {void}
 */
function drag(body, row, status) {
  const start = rows(body).indexOf(row);
  row.classList.add("is-dragging");

  // Listening on the document, not with pointer capture on the handle, so
  // a release outside the table still ends the drag.
  const move = (event) => {
    const target = rows(body).find((other) => {
      if (other === row) return false;
      const box = other.getBoundingClientRect();
      return event.clientY >= box.top && event.clientY <= box.bottom;
    });
    if (!target) return;
    const box = target.getBoundingClientRect();
    if (event.clientY < box.top + box.height / 2) target.before(row);
    else target.after(row);
  };

  const end = () => {
    document.removeEventListener("pointermove", move);
    document.removeEventListener("pointerup", end);
    document.removeEventListener("pointercancel", end);
    row.classList.remove("is-dragging");
    sync(body);
    if (rows(body).indexOf(row) !== start) announce(status, body, row);
  };

  document.addEventListener("pointermove", move);
  document.addEventListener("pointerup", end);
  document.addEventListener("pointercancel", end);
}

/**
 * Renumbers the (hidden) position fields in the order shown and disables
 * the Move up button of the first row and Move down of the last.
 *
 * @param {HTMLTableSectionElement} body the rows' tbody
 * @returns {void}
 */
function sync(body) {
  const all = rows(body);
  all.forEach((row, index) => {
    row.querySelector("[data-position-field] input").value = String(index + 1);
    row.querySelector('[data-move="up"]').disabled = index === 0;
    row.querySelector('[data-move="down"]').disabled = index === all.length - 1;
  });
}

/**
 * Says where a row now is, e.g. "Search moved to position 1 of 5."
 *
 * @param {HTMLElement|null} status the live region
 * @param {HTMLTableSectionElement} body the rows' tbody
 * @param {HTMLTableRowElement} row the row that moved
 * @returns {void}
 */
function announce(status, body, row) {
  if (!status) return;
  const all = rows(body);
  status.textContent = `${row.dataset.label} moved to position ${all.indexOf(row) + 1} of ${all.length}.`;
}

/**
 * @param {HTMLTableSectionElement} body
 * @returns {HTMLTableRowElement[]} the reorderable rows, in order
 */
function rows(body) {
  return Array.from(body.querySelectorAll(":scope > [data-sidebar-row]"));
}
