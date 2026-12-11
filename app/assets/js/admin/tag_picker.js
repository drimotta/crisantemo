// The post editor's tag field: badges with suggestions of existing tags.
//
// Progressive enhancement over a plain text input (name="tags") holding
// tag slugs separated by commas, which is what the server reads. Without
// scripts the admin types that list. With scripts the input becomes a
// hidden field kept in sync, and a new input (an ARIA 1.2 combobox) takes
// its place:
//
// - typing asks the server for matching slugs, debounced (one request per
//   pause, earlier ones aborted), and lists them, plus a "Create" option
//   when the text isn't an existing tag;
// - a space, a comma or Enter adds what was typed as a badge, existing or
//   new; composite names are typed with hyphens ("web-design"), and other
//   characters become hyphens;
// - Up / Down move through the suggestions, Enter or a click picks one,
//   Escape closes them;
// - each badge has an "x" button; Backspace in the empty input removes the
//   last one. Additions and removals are announced in a live region.
//
// Markup contract (admin/posts/_meta_fields): a container [data-tag-picker]
// with data-suggestions-url, wrapping the shared field partial for "tags"
// (a <p class="field"> with its label and input#field-tags).

/** Milliseconds to wait after the last keystroke before asking the server. */
const DEBOUNCE_MS = 200;

/**
 * Enhances every [data-tag-picker] on the page.
 *
 * @param {ParentNode} root where to look (the document by default)
 * @returns {void}
 */
export function setUpTagPickers(root = document) {
  root.querySelectorAll("[data-tag-picker]").forEach(enhance);
}

/**
 * Turns a tag slug as typed into one the server accepts: lowercase ASCII
 * letters and digits joined by single hyphens.
 *
 * @param {string} text what the admin typed
 * @returns {string} the slug, empty when nothing usable is left
 * @example
 *   toSlug("Café Society") // => "cafe-society"
 */
export function toSlug(text) {
  return text
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, "") // drop accents: é → e
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "");
}

/**
 * Builds the badges, the combobox and the suggestions for one picker.
 *
 * @param {HTMLElement} picker the [data-tag-picker] container
 * @returns {void}
 */
function enhance(picker) {
  const source = picker.querySelector("input[name=tags]");
  if (!source) return;
  const url = picker.dataset.suggestionsUrl;
  const field = source.closest(".field");
  const label = field.querySelector("label");

  // Slugs known to exist: the saved ones and any the server suggested.
  // Others get a "new" badge, so a typo doesn't pass for an existing tag.
  const existing = new Set();
  const tags = split(source.value);
  tags.forEach((tag) => existing.add(tag));

  const input = document.createElement("input");
  input.type = "text";
  input.id = `${source.id}-input`;
  input.className = source.className;
  input.placeholder = source.placeholder;
  input.autocomplete = "off";
  input.setAttribute("role", "combobox");
  input.setAttribute("aria-autocomplete", "list");
  input.setAttribute("aria-expanded", "false");
  input.setAttribute("aria-controls", `${source.id}-suggestions`);
  if (source.hasAttribute("aria-describedby")) {
    input.setAttribute("aria-describedby", source.getAttribute("aria-describedby"));
  }
  if (source.hasAttribute("aria-invalid")) input.setAttribute("aria-invalid", "true");
  label.htmlFor = input.id;

  const chips = document.createElement("ul");
  chips.className = "tag-chips";
  chips.setAttribute("aria-label", "Chosen tags");

  const box = document.createElement("div");
  box.className = "tag-picker-box";
  box.append(chips, input);

  const list = document.createElement("ul");
  list.id = `${source.id}-suggestions`;
  list.className = "tag-suggestions";
  list.setAttribute("role", "listbox");
  list.setAttribute("aria-label", "Tag suggestions");
  list.hidden = true;

  const status = document.createElement("span");
  status.className = "sr-only";
  status.setAttribute("role", "status");

  // The original input stays in the form, hidden, as the submitted value.
  source.type = "hidden";
  source.removeAttribute("id");
  source.after(box, list, status);

  let timer = null;
  let request = null;
  let active = -1;

  function sync() {
    source.value = tags.join(", ");
  }

  function renderChips() {
    chips.replaceChildren(
      ...tags.map((tag) => {
        const chip = document.createElement("li");
        chip.className = existing.has(tag) ? "tag-chip" : "tag-chip is-new";
        const name = document.createElement("span");
        name.className = "tag-chip-label";
        name.textContent = tag;
        const remove = document.createElement("button");
        remove.type = "button";
        remove.textContent = "×";
        remove.setAttribute("aria-label", `Remove tag ${tag}`);
        remove.addEventListener("click", () => {
          removeTag(tag);
          input.focus();
        });
        chip.append(name, remove);
        return chip;
      }),
    );
  }

  /** @param {string} text typed or picked text; ignored when empty or a duplicate */
  function addTag(text) {
    const tag = toSlug(text);
    if (tag && !tags.includes(tag)) {
      tags.push(tag);
      sync();
      renderChips();
      status.textContent = `Added tag ${tag}.`;
      if (!existing.has(tag)) confirmExisting(tag);
    }
    input.value = "";
    close();
  }

  /**
   * A tag added before its suggestions arrived (typed, then a space) may
   * still exist: ask, and drop its "new" look if it does.
   *
   * @param {string} tag
   */
  async function confirmExisting(tag) {
    const response = await fetch(`${url}?q=${encodeURIComponent(tag)}`, { headers: { Accept: "application/json" } });
    if (!response.ok) return;
    if ((await response.json()).includes(tag)) {
      existing.add(tag);
      // Only that badge changes: re-rendering all of them would replace
      // elements the admin may be about to click.
      [...chips.children]
        .find((chip) => chip.querySelector(".tag-chip-label").textContent === tag)
        ?.classList.remove("is-new");
    }
  }

  function removeTag(tag) {
    const index = tags.indexOf(tag);
    if (index === -1) return;
    tags.splice(index, 1);
    sync();
    renderChips();
    status.textContent = `Removed tag ${tag}.`;
  }

  function close() {
    clearTimeout(timer);
    request?.abort();
    list.hidden = true;
    list.replaceChildren();
    active = -1;
    input.setAttribute("aria-expanded", "false");
    input.removeAttribute("aria-activedescendant");
  }

  function options() {
    return [...list.querySelectorAll("[role=option]")];
  }

  function highlight(index) {
    const all = options();
    active = all.length === 0 ? -1 : (index + all.length) % all.length;
    all.forEach((option, i) => option.setAttribute("aria-selected", String(i === active)));
    if (active === -1) {
      input.removeAttribute("aria-activedescendant");
    } else {
      input.setAttribute("aria-activedescendant", all[active].id);
      all[active].scrollIntoView({ block: "nearest" });
    }
  }

  /** @param {string} term the slug being typed @param {string[]} slugs matches */
  function showSuggestions(term, slugs) {
    slugs.forEach((slug) => existing.add(slug));
    const choices = slugs.filter((slug) => !tags.includes(slug));
    const items = choices.map((slug) => ({ slug, text: slug, isNew: false }));
    if (!slugs.includes(term) && !tags.includes(term)) {
      items.push({ slug: term, text: `Create “${term}”`, isNew: true });
    }
    list.replaceChildren(
      ...items.map((item, i) => {
        const option = document.createElement("li");
        option.id = `${list.id}-${i}`;
        option.setAttribute("role", "option");
        option.setAttribute("aria-selected", "false");
        option.dataset.slug = item.slug;
        option.textContent = item.text;
        if (item.isNew) option.className = "tag-suggestion-new";
        return option;
      }),
    );
    active = -1;
    list.hidden = items.length === 0;
    input.setAttribute("aria-expanded", String(items.length > 0));
  }

  function suggest() {
    const term = toSlug(input.value);
    clearTimeout(timer);
    request?.abort();
    if (!term) return close();

    timer = setTimeout(async () => {
      request = new AbortController();
      try {
        const response = await fetch(`${url}?q=${encodeURIComponent(term)}`, {
          headers: { Accept: "application/json" },
          signal: request.signal,
        });
        if (!response.ok) return;
        // The text may have changed while waiting: only show current results.
        if (toSlug(input.value) === term) showSuggestions(term, await response.json());
      } catch (error) {
        if (error.name !== "AbortError") throw error;
      }
    }, DEBOUNCE_MS);
  }

  input.addEventListener("input", () => {
    // A pasted or typed separator adds everything before it at once.
    const parts = input.value.split(/[\s,]+/);
    if (parts.length > 1) {
      const rest = parts.pop();
      parts.forEach(addTag);
      input.value = rest;
    }
    suggest();
  });

  input.addEventListener("keydown", (event) => {
    switch (event.key) {
      case "ArrowDown":
      case "ArrowUp":
        if (list.hidden) return;
        event.preventDefault();
        highlight(active + (event.key === "ArrowDown" ? 1 : -1));
        break;
      case "Enter":
        // Never submits the form from here: Enter adds a tag.
        event.preventDefault();
        addTag(active >= 0 ? options()[active].dataset.slug : input.value);
        break;
      case " ":
      case ",":
        event.preventDefault();
        addTag(input.value);
        break;
      case "Backspace":
        if (input.value === "" && tags.length > 0) removeTag(tags[tags.length - 1]);
        break;
      case "Escape":
        if (!list.hidden) {
          event.preventDefault();
          close();
        }
        break;
    }
  });

  // Text left in the input when moving on is kept as a tag, not lost.
  input.addEventListener("blur", () => {
    if (input.value.trim()) addTag(input.value);
    else close();
  });

  // mousedown, not click: picking must happen before the input's blur.
  list.addEventListener("mousedown", (event) => {
    const option = event.target.closest("[role=option]");
    if (!option) return;
    event.preventDefault();
    addTag(option.dataset.slug);
  });

  box.addEventListener("click", (event) => {
    if (event.target === box) input.focus();
  });

  renderChips();
}

/**
 * @param {string} value tag slugs separated by commas
 * @returns {string[]} the slugs, normalised, without blanks or duplicates
 */
function split(value) {
  return [...new Set(value.split(",").map(toSlug).filter(Boolean))];
}
