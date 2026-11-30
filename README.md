# dotfiles (Omarchy)

Stow-based, reproducible setup. Each top-level directory (except `scripts/`) is a stow package.

## Layout

```
AGENTS.md                       -> agent instructions (not stowed)
bash/.bashrc                    -> stowed to ~/.bashrc (user)
hypr/.config/hypr/input.lua     -> stowed to ~/.config/hypr/input.lua (user)
hypr/.config/hypr/bindings.lua  -> stowed to ~/.config/hypr/bindings.lua (user)
git/.config/git/config          -> stowed to ~/.config/git/config (user)
nvim/.config/nvim/                -> stowed to ~/.config/nvim (user, LazyVim)
scripts/codex-config.toml        -> seeds a private ~/.codex/config.toml on first install
opencode/.config/opencode/cli.json -> stowed to ~/.config/opencode/cli.json (user)
starship/.config/starship.toml  -> stowed to ~/.config/starship.toml (user, binary via mise)
mise/.config/mise/config.toml   -> stowed to ~/.config/mise/config.toml (user)
keyd/etc/keyd/keyd.conf         -> stowed to /etc/keyd/keyd.conf (system, needs sudo)
scripts/install.sh               -> reproducible installer (not stowed)
```

## Keyboard setup (this branch)

- **Caps Lock**: tap = `Escape`, hold = `Ctrl` layer; `Caps+H/J/K/L` = plain `Left/Down/Up/Right`, every other key under Caps = `Ctrl` + key. Implemented in `keyd` (`keyd/etc/keyd/keyd.conf`).
- **macOS-style modifiers**: `Super` on the key closest to `Space` (Alt/Super swapped via `altwin:swap_alt_win`). Implemented in Hyprland (`hypr/.config/hypr/input.lua`).

## Fresh machine

```bash
git clone git@github.com:reobin/dotfiles.git ~/dotfiles
cd ~/dotfiles
git checkout omarchy
./scripts/install.sh
```

What the script does: installs `stow` + `keyd`, runs `stow hypr git starship mise`, runs `sudo stow -t / keyd`, enables/starts keyd, reloads Hyprland, bootstraps `mise`.

## Manual (without script)

```bash
omarchy pkg add stow keyd
cd ~/dotfiles
stow hypr                    # ~/.config/hypr/input.lua, bindings.lua
stow git                     # ~/.config/git/config
stow starship                # ~/.config/starship.toml
stow mise                    # ~/.config/mise/config.toml
sudo stow -t / keyd          # /etc/keyd/keyd.conf
sudo systemctl enable --now keyd
hyprctl reload
```
