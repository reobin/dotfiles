# dotfiles (Omarchy)

Stow-based, reproducible setup. Each top-level directory (except `scripts/`) is a stow package.

## Layout

```
hypr/.config/hypr/input.lua   -> stowed to ~/.config/hypr/input.lua (user)
keyd/etc/keyd/keyd.conf       -> stowed to /etc/keyd/keyd.conf (system, needs sudo)
scripts/install-keyboard.sh   -> one-shot installer (not stowed)
```

## Keyboard setup (this branch)

- **Caps Lock**: tap = `Escape`, hold = `Ctrl` layer; `Caps+H/J/K/L` = plain `Left/Down/Up/Right`, every other key under Caps = `Ctrl` + key. Implemented in `keyd` (`keyd/etc/keyd/keyd.conf`).
- **macOS-style modifiers**: `Super` on the key closest to `Space` (Alt/Super swapped via `altwin:swap_alt_win`). Implemented in Hyprland (`hypr/.config/hypr/input.lua`).

## Fresh machine

```bash
git clone git@github.com:reobin/dotfiles.git ~/dotfiles
cd ~/dotfiles
git checkout keyboard
./scripts/install-keyboard.sh
```

What the script does: installs `stow` + `keyd`, runs `stow hypr`, runs `sudo stow -t / keyd`, enables/starts keyd, reloads Hyprland.

## Manual (without script)

```bash
omarchy pkg add stow keyd
cd ~/dotfiles
stow hypr                    # ~/.config/hypr/input.lua
sudo stow -t / keyd          # /etc/keyd/keyd.conf
sudo systemctl enable --now keyd
hyprctl reload
```
