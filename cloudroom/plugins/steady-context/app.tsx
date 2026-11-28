// Cloudroom removes the context-window ring under the composer while a new
// turn starts, until the agent reports fresh usage. This keeps a copy of the
// last ring in its place until the real one comes back. The copy is display
// only, and is dropped when the URL changes so another thread's number never shows.
import { definePluginApp } from "@get-bb/plugin-sdk/app";

const FOOTER = "[data-follow-up-composer-footer]";
const RING = 'button[aria-label^="Context window"]';
const GHOST = "data-steady-context";

let last = new WeakMap<Element, Element>();
let href = location.href;
function sync() {
  if (location.href !== href) {
    href = location.href;
    last = new WeakMap();
    for (const ghost of document.querySelectorAll(`[${GHOST}]`)) ghost.remove();
  }
  for (const footer of document.querySelectorAll(FOOTER)) {
    const ghost = footer.querySelector(`[${GHOST}]`);
    const ring = footer.querySelector(RING);
    if (ring) {
      ghost?.remove();
      last.set(footer, ring);
      continue;
    }
    const prev = last.get(footer);
    const slot = footer.lastElementChild;
    if (ghost || !prev || !slot) continue;
    const copy = prev.cloneNode(true) as HTMLElement;
    copy.setAttribute(GHOST, "");
    copy.removeAttribute("aria-label");
    copy.setAttribute("aria-hidden", "true");
    copy.tabIndex = -1;
    copy.style.pointerEvents = "none";
    slot.appendChild(copy);
  }
}

export default definePluginApp(() => {
  sync();
  // Observer callbacks run before the next paint, so the copy lands with no blank frame.
  new MutationObserver(sync).observe(document.body, { childList: true, subtree: true });
});
