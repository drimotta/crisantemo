// Entry point for the admin's scripts (loaded at the end of the signed-in
// admin layout). Each enhancement is optional: admin forms work without
// JavaScript. It is a separate bundle from the public site's app.js so
// readers never download admin code.
import { setUpReorder } from "./reorder.js";
import { setUpTagPickers } from "./tag_picker.js";
import { setUpImagePickers } from "./image_picker.js";
import { setUpTextFields } from "./text_fields.js";
import { setUpBodyEditors } from "./body_editor.js";

setUpReorder();
setUpTagPickers();
setUpImagePickers();
setUpTextFields();
setUpBodyEditors();
