#!/usr/bin/env bash
# Reproducible install for this machine.
# Run from ~/dotfiles: ./scripts/install.sh
set -euo pipefail

DOTFILES="$HOME/dotfiles"
cd "$DOTFILES"

# 1. Tools (prompts for sudo in this terminal)
if ! command -v stow >/dev/null; then
  omarchy pkg add stow
fi
if ! command -v keyd >/dev/null; then
  omarchy pkg add keyd
fi

# 2. User-level configs (stow -> $HOME)
stow -R hypr       # ~/.config/hypr/input.lua, bindings.lua
stow -R starship   # ~/.config/starship.toml (binary via mise)
stow -R mise       # ~/.config/mise/config.toml

# git: a legacy ~/.gitconfig would override ~/.config/git/config, so back it up
# once if present (kept, just moved aside).
if [ -e "$HOME/.gitconfig" ] && [ ! -L "$HOME/.gitconfig" ]; then
  bak="$HOME/.gitconfig.bak.$(date +%F-%H%M%S)"
  echo "git: moving legacy ~/.gitconfig aside to $bak (repo config takes over)"
  mv "$HOME/.gitconfig" "$bak"
fi
stow -R git        # ~/.config/git/config (aliases, defaults, global ignore)

# Back up local/Omarchy defaults that would block stow (kept, just moved aside).
for _f in ~/.config/nvim ~/.codex/config.toml ~/.config/opencode/cli.json; do
  if [ -e "$_f" ] && [ ! -L "$_f" ]; then
    _bak="$_f.omarchy-bak.$(date +%F-%H%M%S)"
    echo "moving legacy $_f aside to $_bak (repo config takes over)"
    mv "$_f" "$_bak"
  fi
done
unset _f _bak
stow -R nvim       # ~/.config/nvim (LazyVim)
stow -R codex      # ~/.codex/config.toml (codex appends per-project trust entries here; leave those uncommitted)
stow -R opencode   # ~/.config/opencode/cli.json

# 3. System-level keyd config (needs root: stow the package at /)
sudo mkdir -p /etc/keyd
sudo stow -R -t / keyd

# 4. Enable + reload
sudo systemctl enable --now keyd
sudo systemctl restart keyd
hyprctl reload

# 5. mise (version manager for gh, node, starship, ...)
export PATH="$HOME/.local/bin:$PATH"
if ! command -v mise >/dev/null 2>&1; then
  curl https://mise.run | sh
fi
mise trust ~/.config/mise/config.toml 2>/dev/null || true
mise upgrade || true

echo "OK: caps-tap=esc / caps-hold=ctrl-layer + hjkl=arrows, super next to space."
echo "Test with: sudo keyd -m"
