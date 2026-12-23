-- Personal keybinding overrides (dotfiles-managed, stowed to ~/.config/hypr).
-- See current bindings and descriptions:
--   omarchy menu keybindings --print
hl.unbind("SUPER + C")
hl.unbind("SUPER + V")
hl.unbind("SUPER + SHIFT + RETURN")
hl.unbind("SUPER + CTRL + RETURN")
hl.unbind("SUPER + SHIFT + Q")
hl.unbind("SUPER + SHIFT + G")
hl.unbind("SUPER + SHIFT + O")
hl.unbind("SUPER + SHIFT + W")
hl.unbind("SUPER + SHIFT + SLASH")
hl.unbind("SUPER + SHIFT + E")
hl.unbind("SUPER + SHIFT + N")
hl.unbind("SUPER + SHIFT + P")
hl.unbind("SUPER + SHIFT + T")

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
