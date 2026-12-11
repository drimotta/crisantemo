// The post editor's image picker: a 16:10 frame that previews the image.
//
// Progressive enhancement over a file input whose label is the frame
// (admin/posts/_image_field). Without scripts the admin picks a file and
// sees it after saving. With scripts:
//
// - a picked file shows at once in the frame, from a blob: URL (allowed
//   in admin pages' Content-Security-Policy, see Web::SecurityHeaders);
// - a file dropped on the frame is picked the same way;
// - the picker's data-has-image follows whether it holds an image, which
//   shows or hides the alt text field (admin.css).
//
// Markup contract: [data-image-picker] containing input[type=file], the
// label .image-frame, an img[data-image-preview] in it and a
// [data-image-label] naming the action ("Choose an image").

/**
 * Enhances every [data-image-picker] on the page.
 *
 * @param {ParentNode} root where to look (the document by default)
 * @returns {void}
 */
export function setUpImagePickers(root = document) {
  root.querySelectorAll("[data-image-picker]").forEach(enhance);
}

/**
 * @param {HTMLElement} picker the [data-image-picker] container
 * @returns {void}
 */
function enhance(picker) {
  const input = picker.querySelector("input[type=file]");
  const frame = picker.querySelector(".image-frame");
  const preview = picker.querySelector("[data-image-preview]");
  const label = picker.querySelector("[data-image-label]");
  if (!input || !frame || !preview) return;

  // What the frame showed before any pick, restored when the pick is undone.
  const saved = { src: preview.getAttribute("src"), hadImage: picker.hasAttribute("data-has-image") };
  let objectUrl = null;

  function show() {
    const file = input.files[0];
    if (objectUrl) URL.revokeObjectURL(objectUrl);
    objectUrl = null;

    if (file) {
      objectUrl = URL.createObjectURL(file);
      preview.src = objectUrl;
      preview.hidden = false;
    } else if (saved.src) {
      preview.src = saved.src;
    } else {
      preview.removeAttribute("src");
      preview.hidden = true;
    }
    const hasImage = Boolean(file) || saved.hadImage;
    frame.classList.toggle("has-image", !preview.hidden);
    picker.toggleAttribute("data-has-image", hasImage);
    if (label) label.textContent = hasImage ? "Replace image" : "Choose an image";
  }

  input.addEventListener("change", show);

  frame.addEventListener("dragover", (event) => {
    if (![...event.dataTransfer.types].includes("Files")) return;
    event.preventDefault();
    frame.classList.add("is-dragover");
  });
  frame.addEventListener("dragleave", () => frame.classList.remove("is-dragover"));
  frame.addEventListener("drop", (event) => {
    event.preventDefault();
    frame.classList.remove("is-dragover");
    const file = [...event.dataTransfer.files].find((f) => f.type.startsWith("image/"));
    if (!file) return;
    // A DataTransfer is the only way to put a file into an <input type=file>.
    const transfer = new DataTransfer();
    transfer.items.add(file);
    input.files = transfer.files;
    show();
  });
}
