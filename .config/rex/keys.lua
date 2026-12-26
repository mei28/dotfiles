-- Key bindings, following ~/.config/wezterm: its keys.lua and WezTerm's defaults.
-- ctrl+q is the leader, as in WezTerm. ctrl+b stays free for tmux and Herdr
-- running inside Rex.
--
-- Not bound, because Rex has no matching action:
--   ctrl+q b / n                        RotatePanes (here they toggle the sidebar and move to the next tab)
--   ctrl+q 0 / 9                        PaneSelect (activate / swap with active)
--   ctrl+q z                            copy the previous command and its output
--   shift+up/down, shift+pageup/down    ScrollByLine / ScrollByPage outside copy mode
--   ctrl+u                              toggle the background opacity
--   cmd+alt+right click                 rename the tab (Rex keys have no mouse buttons)

-- Pressing the leader twice sends ctrl+q to the program.
rex.bind("ctrl+q>ctrl+q", "pane.send_key", { key = "ctrl+q" })

-- Panes
rex.bind("ctrl+q>\\", "pane.split", { direction = "right" })
rex.bind("ctrl+q>-", "pane.split", { direction = "down" })
-- ctrl+q x and the other closing keys are in close.lua, because they ask first.
-- ctrl+q g, which floats Rex Explorer's Git view over the window, is in explorer.lua beside
-- its action.
rex.bind("ctrl+q>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+q>left", "pane.focus", { direction = "left" })
rex.bind("ctrl+q>l", "pane.focus", { direction = "right" })
rex.bind("ctrl+q>right", "pane.focus", { direction = "right" })
rex.bind("ctrl+q>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+q>up", "pane.focus", { direction = "up" })
rex.bind("ctrl+q>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+q>down", "pane.focus", { direction = "down" })

-- Tabs and the sidebar, on the letters Herdr uses for its own (ctrl+b n / p / b).
rex.bind("ctrl+q>n", "client.tab.next")
rex.bind("ctrl+q>p", "client.tab.previous")
rex.bind("ctrl+q>b", "client.sidebar.toggle")

-- ctrl+q r enters resize_pane; escape or q leaves it.
rex.bind("ctrl+q>r", "client.mode.enter", { name = "resize_pane" })
rex.bind("resize_pane/h", "pane.resize", { amount = 1, direction = "left" })
rex.bind("resize_pane/j", "pane.resize", { amount = 1, direction = "down" })
rex.bind("resize_pane/k", "pane.resize", { amount = 1, direction = "up" })
rex.bind("resize_pane/l", "pane.resize", { amount = 1, direction = "right" })
rex.bind("resize_pane/left", "pane.resize", { amount = 1, direction = "left" })
rex.bind("resize_pane/down", "pane.resize", { amount = 1, direction = "down" })
rex.bind("resize_pane/up", "pane.resize", { amount = 1, direction = "up" })
rex.bind("resize_pane/right", "pane.resize", { amount = 1, direction = "right" })
rex.bind("resize_pane/escape", "client.mode.exit")
rex.bind("resize_pane/q", "client.mode.exit")

-- WezTerm sends SendString("\n"); LF is the character ctrl+j sends.
rex.bind("shift+enter", "pane.send_key", { key = "ctrl+j" })

-- WezTerm defaults that differ from Rex's. Each line replaces the Rex default named after it.
rex.bind("cmd+r", "client.config.reload") -- refresh the session list

-- cmd+n and shift+cmd+n keep Rex's defaults, a new session and a new window, although
-- WezTerm opens a window on cmd+n: sessions are what Rex is used for here.

-- Rex splits the pane on cmd+enter; WezTerm binds nothing there, so the key goes to the program.
rex.unbind("cmd+enter")

-- WezTerm's ctrl+shift defaults for the actions keys.lua gives no leader key.
rex.bind("ctrl+shift+z", "pane.zoom")
rex.bind("ctrl+shift+x", "pane.copy_mode.enter")
rex.bind("ctrl+shift+p", "client.palette.toggle")
