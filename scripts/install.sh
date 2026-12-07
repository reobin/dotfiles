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
omarchy pkg add proton-vpn-gtk-app
omarchy pkg add isync

# 2. User-level configs (stow -> $HOME)
for package in hypr starship mise git nvim codex opencode stay-awake; do
  while IFS= read -r -d '' source; do
    target="$HOME/${source#"$DOTFILES/$package/"}"
    if [ -L "$target" ] && [ "$(readlink -- "$target")" = "$source" ]; then
      relative_source=$(realpath -s --relative-to="$(dirname -- "$target")" -- "$source")
      ln -sfnT -- "$relative_source" "$target"
    fi
  done < <(find "$DOTFILES/$package" -mindepth 1 -print0)
done

stow -R hypr       # ~/.config/hypr/input.lua, bindings.lua
stow -R aerc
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
for _f in ~/.config/nvim ~/.config/opencode/cli.json; do
  if [ -e "$_f" ] && [ ! -L "$_f" ]; then
    _bak="$_f.omarchy-bak.$(date +%F-%H%M%S)"
    echo "moving legacy $_f aside to $_bak (repo config takes over)"
    mv "$_f" "$_bak"
  fi
done
unset _f _bak
stow -R nvim       # ~/.config/nvim (LazyVim)

codex_config="$HOME/.codex/config.toml"
codex_defaults="$DOTFILES/scripts/codex-config.toml"
mkdir -p "$HOME/.codex"
if [ -L "$codex_config" ] && [ "$(realpath -m -- "$codex_config")" = "$DOTFILES/codex/.codex/config.toml" ]; then
  codex_source="$codex_defaults"
  if [ -f "$codex_config" ]; then
    codex_source="$codex_config"
  fi
  codex_temp=$(mktemp "$HOME/.codex/config.toml.XXXXXXXX")
  cat "$codex_source" > "$codex_temp"
  mv -T -- "$codex_temp" "$codex_config"
elif [ ! -e "$codex_config" ] && [ ! -L "$codex_config" ]; then
  install -m 600 "$codex_defaults" "$codex_config"
fi
stow -R --ignore='(^|/)config\.toml$' codex
stow -R opencode   # ~/.config/opencode/cli.json
stow -R herdr-app  # ~/.config/herdr-app/workbench-corners
stow -R stay-awake
systemctl --user enable stay-awake-lid.service
systemctl --user restart stay-awake-lid.service

# 3. System-level keyd config (needs root: stow the package at /)
sudo mkdir -p /etc/keyd
if [ -f /etc/keyd/keyd.conf ] && [ ! -L /etc/keyd/keyd.conf ]; then
  sudo mv /etc/keyd/keyd.conf "/etc/keyd/keyd.conf.bak.$(date +%F-%H%M%S)"
fi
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
