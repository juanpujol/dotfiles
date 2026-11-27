// Hides Cloudroom's "You're out of Cloud Credits" card. VPS threads get it from
// the cloud status check even though they don't spend sandbox credits.
// The card is the element labelled "Cloud usage limit". It stays visible when a
// message is actually waiting for Cloud ("Your message is saved..."), since then
// its "Run it on Local" button is the way out.
import { definePluginApp } from "@get-bb/plugin-sdk/app";

const CARD = '[aria-label="Cloud usage limit"]';
const BLOCKED = "your message is saved";

function hide(root: ParentNode) {
  for (const card of root.querySelectorAll<HTMLElement>(CARD)) {
    const text = (card.textContent ?? "").replace(/’/g, "'").toLowerCase();
    const show = text.includes(BLOCKED);
    const display = show ? "" : "none";
    if (card.style.display !== display) card.style.display = display;
  }
}

export default definePluginApp(() => {
  hide(document);
  new MutationObserver(() => hide(document)).observe(document.body, { childList: true, subtree: true });
});
