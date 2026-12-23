rex.bind("alt+n", "session.new")
rex.bind("alt+j", "session.next")
rex.bind("alt+k", "session.previous")
rex.bind("alt+shift+.", "session.switch")
rex.bind("shift+f2", "session.rename")
rex.bind("alt+shift+q", "session.close")

rex.bind("alt+t", "client.tab.new")
rex.bind("alt+shift+w", "client.tab.close")
rex.bind("alt+h", "client.tab.previous")
rex.bind("alt+l", "client.tab.next")
rex.bind("ctrl+shift+tab", "client.tab.previous")
rex.bind("ctrl+tab", "client.tab.next")
rex.bind("alt+shift+h", "client.tab.move.backward")
rex.bind("alt+shift+l", "client.tab.move.forward")
rex.bind("f2", "client.tab.rename")
for i = 1, 9 do
  rex.bind("alt+" .. i, "client.tab.goto", { index = i })
end

rex.bind("alt+enter", "pane.split.auto")
rex.bind("alt+w", "pane.close")
rex.bind("alt+m", "pane.zoom")
for _, direction in ipairs({ "left", "right", "up", "down" }) do
  rex.bind("alt+" .. direction, "pane.focus." .. direction)
  rex.bind("alt+shift+" .. direction, "pane.move." .. direction)
  rex.bind("ctrl+alt+" .. direction, "pane.resize", { direction = direction })
end

rex.bind("alt+b", "client.sidebar.toggle")
rex.bind("alt+shift+p", "client.palette.toggle")
