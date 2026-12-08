-- Rex config — ported from ~/.config/ghostty/config
-- Only keybindings live here. Font, colors, padding, cursor and option-as-alt
-- are Rex.app settings (Settings… / cmd+,), not part of init.lua.
--
-- Check:  rex config check
-- Apply:  rex config reload
-- Verify: rex keymap

-- ctrl+cmd+h/j/k/l resize splits (ghostty used hyper+arrows: resize_split:<dir>,100).
-- Rex's amount is a percentage of the split, not pixels; 5 is Rex's default.
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+cmd+" .. key, "pane.resize", { direction = dir, amount = 5 })
end

-- ctrl+h/j/k/l: rex-navigator.nvim (github.com/rvdeguzman/rex-navigator.nvim).
-- The key reaches the pane when it runs (n)vim or fzf; otherwise Rex moves focus.
-- Neovim hands off to `rex focus DIR` at its own edge. Until lazy.nvim installs
-- the plugin, fall back to plain pane focus.
local ok, err = pcall(function()
  dofile(os.getenv("HOME") .. "/.local/share/nvim/lazy/rex-navigator.nvim/rex/navigator.lua").setup()
end)
if not ok then
  rex.log("rex-navigator not loaded: " .. tostring(err))
  for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
    rex.bind("ctrl+" .. key, "pane.focus", { direction = dir, wrap = false })
  end
end

-- cmd+h/l also move left/right between splits (cmd+j/k switch sessions, see below;
-- use ctrl+j/k to move up/down). macOS's app-menu "Hide" (cmd+h) can't be changed from
-- init.lua; it's moved to ctrl+opt+shift+cmd+h via a per-app menu override
-- (takes effect after quitting and reopening Rex):
--   defaults write com.superlogical.rex NSUserKeyEquivalents \
--     -dict "Hide Rex Beta" '@~^$h' "Hide Rex" '@~^$h'
-- Undo: defaults delete com.superlogical.rex NSUserKeyEquivalents
for key, dir in pairs({ h = "left", l = "right" }) do
  rex.bind("cmd+" .. key, "pane.focus", { direction = dir, wrap = false })
end

-- cmd+o opens the session switcher ("Change Session…").
rex.bind("cmd+o", "session.switch")

-- cmd+j / cmd+k go to the next / previous session.
rex.bind("cmd+j", "session.next")
rex.bind("cmd+k", "session.previous")

-- cmd+r renames the current session; cmd+shift+r refreshes sessions.
rex.bind("cmd+r", "session.rename")
rex.bind("cmd+shift+r", "session.refresh")

-- cmd+shift+o shows the Activity sidebar (in addition to Rex's default cmd+.).
rex.bind("cmd+shift+o", "client.sidebar.activity.toggle")

-- cmd+n opens a new session; cmd+shift+n opens a new window.
rex.bind("cmd+n", "session.new")
rex.bind("cmd+shift+n", "client.window.new")

-- ctrl+cmd+p / ctrl+cmd+n go back / forward through the panes you visited, across
-- tabs and sessions. Rex's defaults alt+cmd+[ / alt+cmd+] still work.
rex.bind("ctrl+cmd+p", "client.navigate.back")
rex.bind("ctrl+cmd+n", "client.navigate.forward")

-- Plugins below are Git checkouts beside this file, cloned by `make externals`.

-- cmd+shift+f: fzf over ~/repos; switches to that project's session, creating it
-- if needed. The float hands the pick back through `rex do`, which needs
-- Remote Control (Settings → Rex Server).
require("rex-sessionizer").setup{ work_dir = "~/repos" }
rex.bind("cmd+shift+f", "sessionizer")

-- Floating terminals that hide and come back with the program still running.
-- Lazygit moves off its default cmd+shift+g, which Rex uses for Go to Directory.
-- cmd+shift+y (Pluck) copies a URL or path from the visible panes by typing its hint.
require("rex-floaters").setup()
for _, b in ipairs(rex.bindings{ action = "floaters_lazygit_toggle" }) do rex.unbind(b) end
rex.bind("ctrl+cmd+g", "floaters_lazygit_toggle")
rex.bind("cmd+shift+b", "floaters_btop_toggle")
