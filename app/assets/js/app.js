import "../css/app.css";

// Progressive enhancements for the public site. Everything here is
// optional: without scripts the sidebar sits below the content, the theme
// follows the system setting, and sharing falls back to plain links.

/**
 * Collapsible sidebar (below 960px; see app.css).
 *
 * The toggle reports its state with aria-expanded. Esc closes the
 * sidebar and returns focus to the toggle.
 */
function setUpSidebar() {
  const toggle = document.querySelector(".sidebar-toggle");
  const sidebar = document.getElementById("sidebar");
  if (!toggle || !sidebar) return;

  toggle.hidden = false;

  const setOpen = (open) => {
    toggle.setAttribute("aria-expanded", String(open));
    sidebar.toggleAttribute("data-open", open);
  };

  toggle.addEventListener("click", () => {
    const open = toggle.getAttribute("aria-expanded") !== "true";
    setOpen(open);
    if (open) sidebar.querySelector("a, input, button")?.focus();
  });

  document.addEventListener("keydown", (event) => {
    if (event.key !== "Escape" || toggle.getAttribute("aria-expanded") !== "true") return;
    setOpen(false);
    toggle.focus();
  });
}

/**
 * Light/dark toggle. The choice is saved in localStorage (never a
 * cookie) and applied before paint by theme/app.js on the next page.
 */
function setUpThemeToggle() {
  const button = document.querySelector("[data-theme-toggle]");
  if (!button) return;

  button.hidden = false;
  const root = document.documentElement;
  const current = () =>
    root.dataset.theme ||
    (window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light");

  const sync = () => button.setAttribute("aria-pressed", String(current() === "dark"));
  sync();

  button.addEventListener("click", () => {
    const next = current() === "dark" ? "light" : "dark";
    root.dataset.theme = next;
    try {
      window.localStorage.setItem("theme", next);
    } catch (_error) {
      // Storage unavailable: the choice lasts for this page only.
    }
    sync();
  });
}

/**
 * "Copy link" share button: copies the post URL and announces it through
 * a live region. Hidden when the Clipboard API is unavailable.
 */
function setUpCopyLink() {
  document.querySelectorAll("[data-copy-link]").forEach((button) => {
    if (!navigator.clipboard) return;

    button.hidden = false;
    const status = document.getElementById(button.getAttribute("aria-describedby") || "");
    button.addEventListener("click", async () => {
      await navigator.clipboard.writeText(button.dataset.copyLink);
      if (status) status.textContent = button.dataset.copiedMessage;
    });
  });
}

setUpSidebar();
setUpThemeToggle();
setUpCopyLink();
