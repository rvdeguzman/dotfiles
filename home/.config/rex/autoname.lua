-- Name each Rex tab after its focused pane: the directory at a shell prompt,
-- or "program · directory" while something else runs (nvim · notes, pi · rv).
--
-- Tabs you rename yourself are left alone: the script only replaces Rex's
-- generated "Window 1a2b3c4d" labels and labels it set itself.
--
-- Run:  rex do ~/.config/rex/autoname.lua --all
-- Runs at login via ~/Library/LaunchAgents/com.rv.rex-autoname.plist
-- Logs: ~/Library/Logs/rex-autoname.log

local HOME = os.getenv("HOME")
local STATE = HOME .. "/.local/state/rex-autoname.tsv"
local SHELLS = { zsh = true, bash = true, fish = true, sh = true, nu = true }
local INTERPRETERS = { "^python", "^node", "^ruby", "^perl", "^bun", "^deno" }

-- window_id -> { label = what this script last named it, session = its session_id },
-- kept across restarts
local ours = {}

local function load_state()
  local f = io.open(STATE)
  if not f then return end
  for line in f:lines() do
    local id, session, label = line:match("^([^\t]+)\t([^\t]+)\t(.*)$")
    if id then ours[id] = { label = label, session = session } end
  end
  f:close()
end

local function save_state()
  local f = io.open(STATE, "w")
  if not f then return end
  for id, e in pairs(ours) do f:write(id, "\t", e.session, "\t", e.label, "\n") end
  f:close()
end

local function basename(path)
  return path and path:match("([^/]+)/?$")
end

local function dir_name(cwd)
  if not cwd then return nil end
  if cwd == HOME then return "~" end
  return basename(cwd)
end

local function program_name(fg)
  local prog = basename(fg.argv0 or fg.name):gsub("^%-", "")
  if fg.script then
    for _, pattern in ipairs(INTERPRETERS) do
      if prog:match(pattern) then return basename(fg.script) end
    end
  end
  return prog
end

local function label_for(fg)
  local dir = dir_name(fg.cwd)
  local prog = program_name(fg)
  if SHELLS[prog] or not prog then return dir end
  if not dir then return prog end
  return prog .. " · " .. dir
end

local function window_with_block(block_id)
  local view = rex.session.view{}
  if not view then return nil end
  for _, w in ipairs(view.windows) do
    for _, layer in ipairs(w.layers or {}) do
      for _, b in ipairs(layer.blocks or {}) do
        if b.block_id == block_id then return w end
      end
    end
  end
end

local function is_ours_to_rename(w)
  local mine = ours[w.window_id]
  return w.label:match("^Window %x+$") or (mine and w.label == mine.label)
end

rex.on("terminal.process_changed", function(ctx, ev)
  if not ev.foreground then return end
  local w = window_with_block(ctx.block_id)
  if not w or w.focused_block_id ~= ctx.block_id then return end
  if not is_ours_to_rename(w) then return end

  local label = label_for(ev.foreground)
  if not label or label == w.label then return end

  local ok, err = rex.session.set_window_label{ window_id = w.window_id, label = label }
  if not ok then
    print("rename " .. w.window_id .. " failed: " .. tostring(err))
    return
  end
  ours[w.window_id] = { label = label, session = ctx.session_id }
  save_state()
end)

rex.on("window_closed", function(ctx, ev)
  if ours[ev.window_id] then
    ours[ev.window_id] = nil
    save_state()
  end
end)

-- Closing a session doesn't send window_closed for its tabs.
local function forget_sessions(is_gone)
  local changed = false
  for id, e in pairs(ours) do
    if is_gone(e.session) then ours[id] = nil; changed = true end
  end
  if changed then save_state() end
end

rex.on("session_destroyed", function(ctx, ev)
  forget_sessions(function(s) return s == ev.session_id end)
end)

rex.exec{ "mkdir", "-p", HOME .. "/.local/state" }
load_state()
local list = rex.call("session.list")
if list then
  local live = {}
  for _, s in ipairs(list.sessions) do live[s.session_id] = true end
  forget_sessions(function(s) return not live[s] end)
end
