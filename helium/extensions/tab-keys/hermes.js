const destinations = { KeyI: "inbox", KeyC: "chat" };

function navigateHermes(event) {
  if (!event.altKey || event.ctrlKey || event.metaKey || event.shiftKey || event.isComposing) return;

  const destination = destinations[event.code];
  if (!destination) return;

  const button = document.querySelector(
    `nav[data-slot="global-nav"] button[data-nav-spot="${destination}"]`,
  );
  if (!button) return;

  event.preventDefault();
  event.stopPropagation();
  if (!event.repeat && !button.hasAttribute("aria-current")) button.click();
}

window.addEventListener("keydown", navigateHermes, true);

async function findMenuItem(label) {
  for (let frame = 0; frame < 30; frame++) {
    const item = [...document.querySelectorAll('[role="menuitem"]')].find(
      (element) => element.textContent.trim() === label,
    );
    if (item) return item;
    await new Promise(requestAnimationFrame);
  }
}

// Hermes's archive shortcut acts on the chat in the main tab even when another
// tab's chat is open, so an open chat row is archived from its own menu instead.
// Agent cards open their chat in the main tab, so the shortcut still suits them.
async function archiveOpenChat(event) {
  if (event.code !== "Period" || !event.ctrlKey || !event.metaKey || event.altKey || event.shiftKey) return;

  const row = document
    .querySelector('.portal-session-row[aria-current="page"]')
    ?.closest("[data-session-key]");
  if (!row || row.dataset.sessionKey.includes("__hermes-new-session-draft__")) return;

  event.preventDefault();
  event.stopImmediatePropagation();
  if (event.repeat) return;

  const { x, y } = row.getBoundingClientRect();
  row.dispatchEvent(
    new MouseEvent("contextmenu", { bubbles: true, cancelable: true, button: 2, clientX: x, clientY: y }),
  );
  (await findMenuItem("Archive"))?.click();
}

// The content script loads at document_start, so this sees the key before Hermes does.
window.addEventListener("keydown", archiveOpenChat, true);

// An agent's card opens its lead chat; only its other chats get session rows.
const keyOf = (row) =>
  row?.closest("[data-session-key]")?.dataset.sessionKey ??
  row?.closest('[data-slot="agent-group"]')?.getAttribute("aria-label");

let pending = null;

function stepChat(offset) {
  const rows = [...document.querySelectorAll(".portal-agent-chat, .portal-session-row")].filter(
    (row) => row.getClientRects().length,
  );
  if (!rows.length) return;

  const keys = rows.map(keyOf);
  const current = keyOf(rows.find((row) => row.getAttribute("aria-current") === "page"));

  // Hermes marks the chat it opens a moment after the click, so a quick second
  // press steps from the chat the first one went to.
  const base =
    pending && keys.includes(pending.key) && [pending.from, pending.key].includes(current)
      ? pending.key
      : current;

  const index = keys.indexOf(base);
  const next =
    index === -1
      ? offset > 0 ? 0 : rows.length - 1
      : (index + offset + rows.length) % rows.length;

  pending = { key: keys[next], from: current };
  rows[next].click();
}

chrome.runtime.onMessage.addListener((message) => {
  if (message.stepChat) stepChat(message.stepChat);
});
