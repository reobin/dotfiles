-- Personal keybinding overrides (dotfiles-managed, stowed to ~/.config/hypr).
-- See current bindings and descriptions:
--   omarchy menu keybindings --print
--
-- Direction: herdr-app keeps its cmd-* bindings (macOS) AND alt-* alternates
-- for the same actions (see herdr-config keys.json). On Omarchy, use the Alt
-- chord inside herdr; the Cmd/Super chord stays a global Omarchy bind, except
-- for the destructive ones unbound below. After ANY change here:
--   hyprctl reload && hyprctl configerrors

-- Destructive inside herdr-app: unbound so the keystroke reaches the app.
-- Close windows with SUPER + Q (unchanged).
hl.unbind("SUPER + C") -- was: Universal copy (sends Ctrl+C, a SIGINT in a herdr terminal; herdr copy is cmd-c / ctrl-shift-c)
hl.unbind("SUPER + V") -- was: Universal paste (triggered paste_image; herdr paste is cmd-v / ctrl-shift-v)

-- Preinstalled launcher binds that collide with herdr chords. The launchers
-- stay available through the Omarchy menu (SUPER + SPACE). Non-colliding
-- launchers (Files, ChatGPT, Music, Maps, Calendar, ...) are untouched.
hl.unbind("SUPER + SHIFT + RETURN") -- was: Browser (herdr smart-split.shell is cmd-shift-enter / alt-shift-enter)
hl.unbind("SUPER + CTRL + RETURN") -- was: Herdr terminal launcher (herdr editor is cmd-ctrl-enter / ctrl-alt-enter)
hl.unbind("SUPER + SHIFT + Q") -- was: Calculator (herdr close-space is cmd-shift-q / alt-shift-q)
hl.unbind("SUPER + SHIFT + G") -- was: Signal (herdr open-pr is cmd-shift-g / alt-shift-g)
hl.unbind("SUPER + SHIFT + O") -- was: Obsidian (herdr terminal.open is cmd-shift-o / alt-shift-o)
hl.unbind("SUPER + SHIFT + W") -- was: Omawrite (herdr close-tab is cmd-shift-w / alt-shift-w)
hl.unbind("SUPER + SHIFT + SLASH") -- was: Passwords (herdr help is cmd-shift-/ / alt-shift-/)
hl.unbind("SUPER + SHIFT + E") -- was: Email (herdr open-repo is cmd-shift-e / alt-shift-e)
hl.unbind("SUPER + SHIFT + N") -- was: Editor (herdr new-space is cmd-shift-n / alt-shift-n)
hl.unbind("SUPER + SHIFT + P") -- was: Google Photos (herdr palette is cmd-shift-p / alt-shift-p)
hl.unbind("SUPER + SHIFT + T") -- was: Activity (herdr restore is cmd-shift-t / alt-shift-t)

local function focus_or_launch(matches, command)
  return function()
    local workspace = hl.get_active_workspace()
    local target

    for _, window in ipairs(hl.get_windows()) do
      if matches(window) then
        if workspace and window.workspace and window.workspace.id == workspace.id then
          target = window
          break
        end
        target = target or window
      end
    end

    if target then
      hl.dispatch(hl.dsp.focus({ window = "address:" .. target.address }))
    else
      hl.exec_cmd(command)
    end
  end
end

-- XKB maps both F23 and the dedicated touchpad-off key to XF86TouchpadOff.
hl.unbind("XF86TouchpadOff")
o.bind("code:540", "Disable touchpad", "omarchy-device-touchpad off", { locked = true })

-- keyd maps Tab+J, Tab+K, and Tab+M to F23 (code 201), F24, and F19.
o.bind("code:201", "Herdr", focus_or_launch(function(window)
  return window.class == "herdr-app"
end, o.launch("herdr-app")))

o.bind("F24", "Browser", focus_or_launch(function(window)
  for _, tag in ipairs(window.tags or {}) do
    local name = tag:gsub("%*$", "")
    if name == "chromium-based-browser" or name == "firefox-based-browser" then
      return true
    end
  end
end, "omarchy-launch-browser"))

o.bind("F19", "Mail", {
  launch = [[foot --app-id=org.omarchy.aerc-mail --title=aerc-mail --font="JetBrainsMono Nerd Font:size=12" "$HOME/dotfiles/scripts/aerc-mail"]],
  focus = "^org[.]omarchy[.]aerc-mail$",
})
