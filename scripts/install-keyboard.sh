#!/usr/bin/env bash
# Reproducible install for the keyboard setup.
# Run from ~/dotfiles: ./scripts/install-keyboard.sh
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

# 2. User-level Hyprland config (stow -> ~/.config/hypr/input.lua)
stow -R hypr

# 3. System-level keyd config (needs root: stow the package at /)
sudo mkdir -p /etc/keyd
sudo stow -R -t / keyd

# 4. Enable + reload
sudo systemctl enable --now keyd
sudo systemctl restart keyd
hyprctl reload

echo "OK: caps-tap=esc / caps-hold=ctrl-layer + hjkl=arrows, super next to space."
echo "Test with: sudo keyd -m"
