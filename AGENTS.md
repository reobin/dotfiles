# Agent Instructions

When working on this Omarchy dotfiles repository:

- Make changes directly to files in this repo
- Do NOT modify system files outside this repo (for example `~/.config/hypr/input.lua`, `~/.config/git/config`, or `/etc/keyd/keyd.conf`)
- Each top-level directory (except `scripts/`) is a stow package mirroring its target path, linked into place with `stow`:
  - `hypr/.config/hypr/...` → `~/.config/hypr/...` via `stow hypr`
  - `git/.config/git/...`, `starship/.config/...`, `mise/.config/...` → `$HOME` via `stow <pkg>`
  - `keyd/etc/keyd/...` → `/etc/keyd/...` via `sudo stow -t / keyd` (system target, needs root)
- `scripts/install.sh` is the reproducible installer — re-run it to apply/update. Keep it idempotent.
- When the user asks to install, configure, enable, or add a tool, treat that as a request to make the change reproducible in this repo first, not as a one-off system mutation.
- Prefer updating `scripts/install-*.sh`, `mise/.config/mise/config.toml`, stow-managed config, or `omarchy pkg` lines in the script so the change is applied via the installer.
- Only perform direct machine-local installation outside the repo if the user explicitly asks for a one-off/manual install or if repo automation is not feasible.
- Default assumption: if it can live in this repo, it should.
- This repo is public. Keep anything tied to an employer or a work machine out of it, including its tool names, plugins, and paths.
- Coding agents' config (Claude Code, Codex, OpenCode, Pi settings, hooks, MCP servers, and plugins) lives in the private `~/ai` repo, which its `./init` installs. This repo only installs the agents themselves.
- Commit style in this repo is context-first, not conventional commits. Do not use prefixes like `feat:`, `fix:`, or `chore:`.
- Write commit subjects as `<context>: <short subject>`, where the context is the main area changed, for example `hypr: ...`, `keyd: ...`, `git: ...`, `starship: ...`, `mise: ...`, or `scripts: ...`.
- When a change touches multiple areas, choose the context for the primary user-facing impact rather than the largest diff.
- **Never auto-commit changes** — only commit when explicitly requested.
- **Never checkout other branches** — dotfiles are symlinked, so switching branches breaks the system config. Use `git worktree` to work on other branches in a separate directory.
- **Never leave a branch behind when committing and pushing** — if committing to another branch or worktree, fetch first and rebase or otherwise bring it up to date before pushing.
