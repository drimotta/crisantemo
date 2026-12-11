// Entry point for the admin's scripts (loaded at the end of the signed-in
// admin layout). Each enhancement is optional: admin forms work without
// JavaScript. It is a separate bundle from the public site's app.js so
// readers never download admin code.
import { setUpSidebarOrder } from "./sidebar_order.js";

setUpSidebarOrder();
