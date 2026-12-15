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
