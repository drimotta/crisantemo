// The post editor's body: Edit and Preview tabs over the Markdown.
//
// Progressive enhancement: without scripts the body is a plain textarea
// of Markdown and the tabs stay hidden. With scripts (WAI-ARIA tabs
// pattern, automatic activation):
//
// - Edit (the initial tab) shows the textarea, Markdown unrendered;
// - Preview posts the Markdown to the server's preview endpoint, which
//   renders it with the public pages' pipeline (Content::Markdown, so the
//   HTML is already sanitized), and shows it read-only, set like the
//   published body (.body);
// - Left / Right / Home / End move between the tabs.
//
// Markup contract (admin/posts/_body_field): [data-body-editor] with
// data-preview-url, a hidden [role=tablist] of two [role=tab] buttons
// (aria-controls naming their panels), [data-body-edit] holding the
// textarea and an empty, hidden [data-body-preview]. The CSRF token is
// read from the enclosing form's _csrf field.

/**
 * Enhances every [data-body-editor] on the page.
 *
 * @param {ParentNode} root where to look (the document by default)
 * @returns {void}
 */
export function setUpBodyEditors(root = document) {
  root.querySelectorAll("[data-body-editor]").forEach(enhance);
}

/**
 * @param {HTMLElement} editor the [data-body-editor] container
 * @returns {void}
 */
function enhance(editor) {
  const tablist = editor.querySelector("[role=tablist]");
  const tabs = [...tablist.querySelectorAll("[role=tab]")];
  const editPanel = editor.querySelector("[data-body-edit]");
  const previewPanel = editor.querySelector("[data-body-preview]");
  const textarea = editPanel.querySelector("textarea");
  const csrf = editor.closest("form")?.querySelector("input[name=_csrf]")?.value;
  const panels = [editPanel, previewPanel];

  tabs.forEach((tab, i) => {
    panels[i].setAttribute("role", "tabpanel");
    panels[i].setAttribute("aria-labelledby", tab.id);
  });
  // The preview has no focusable content of its own: make it reachable.
  previewPanel.tabIndex = 0;
  tablist.hidden = false;

  let request = null;

  async function renderPreview() {
    request?.abort();
    request = new AbortController();
    previewPanel.setAttribute("aria-busy", "true");
    previewPanel.textContent = "Loading the preview…";
    const data = new FormData();
    data.append("_csrf", csrf || "");
    data.append("markdown", textarea.value);
    try {
      const response = await fetch(editor.dataset.previewUrl, { method: "POST", body: data, signal: request.signal });
      if (!response.ok) throw new Error(`HTTP ${response.status}`);
      // Sanitized on the server by Content::Markdown, as on public pages.
      previewPanel.innerHTML = await response.text();
    } catch (error) {
      if (error.name === "AbortError") return;
      previewPanel.textContent = "The preview couldn't load. Try again, or save the draft and preview it.";
    } finally {
      previewPanel.removeAttribute("aria-busy");
    }
  }

  /** @param {number} index 0 for Edit, 1 for Preview @param {boolean} focus move focus to the tab */
  function select(index, focus = false) {
    tabs.forEach((tab, i) => {
      const selected = i === index;
      tab.setAttribute("aria-selected", String(selected));
      tab.tabIndex = selected ? 0 : -1;
      panels[i].hidden = !selected;
    });
    if (focus) tabs[index].focus();
    if (index === 1) renderPreview();
    else request?.abort();
  }

  tablist.addEventListener("click", (event) => {
    const tab = event.target.closest("[role=tab]");
    if (tab) select(tabs.indexOf(tab));
  });

  tablist.addEventListener("keydown", (event) => {
    const current = tabs.indexOf(document.activeElement);
    if (current === -1) return;
    const last = tabs.length - 1;
    const next = { ArrowRight: current === last ? 0 : current + 1, ArrowLeft: current === 0 ? last : current - 1,
                   Home: 0, End: last }[event.key];
    if (next === undefined) return;
    event.preventDefault();
    select(next, true);
  });
}
