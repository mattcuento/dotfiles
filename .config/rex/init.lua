-- Rex config. Everything not bound here uses Rex's defaults
-- (see `rex keymap` and the command palette, shift+cmd+p).

-- Modifiers: change one of these to rebind its whole group.
local SPLIT = "cmd"  -- splits:           SPLIT + r/l/u/d
local NAV   = "alt"  -- focus:            NAV + h/j/k/l
                     -- resize:           NAV + shift + h/j/k/l
                     -- move tab:         NAV + i / NAV + o
                     -- rename tab/session: NAV + r / NAV + shift + r
local RESIZE_STEP = 5 -- percent per press

local DIRS = { h = "left", j = "down", k = "up", l = "right" }

-- Splits: r/l/u/d = right/left/up/down. Replaces Rex's cmd+d (split right)
-- and cmd+r (Refresh Sessions).
for key, dir in pairs({ r = "right", l = "left", u = "up", d = "down" }) do
  rex.bind(SPLIT .. "+" .. key, "pane.split", { direction = dir })
end

-- Focus and resize with hjkl, shared with Neovim via smart-splits.nvim:
-- when Neovim is the foreground process the key is handed to it (it moves
-- between its own splits and calls back into Rex at the edge); otherwise Rex
-- moves/resizes panes. The Rex half of the backend is loaded from lazy.nvim's
-- checkout (see .config/nvim/lua/plugins/smart-splits.lua). Without it, fall
-- back to plain Rex focus/resize.
local SMART_SPLITS = os.getenv("HOME")
  .. "/.local/share/nvim/lazy/smart-splits-backend-rex/rex/lua/smart-splits-rex/init.lua"
local ok, smart_splits = pcall(dofile, SMART_SPLITS)
if ok then
  smart_splits.setup({ resize_amount = RESIZE_STEP })
end

for key, dir in pairs(DIRS) do
  local focus, resize = NAV .. "+" .. key, NAV .. "+shift+" .. key
  if ok then
    rex.bind(focus, "smart_splits_focus", { direction = dir, key = focus })
    rex.bind(resize, "smart_splits_resize", { direction = dir, key = resize, amount = RESIZE_STEP })
  else
    rex.bind(focus, "pane.focus", { direction = dir })
    rex.bind(resize, "pane.resize", { direction = dir, amount = RESIZE_STEP })
  end
end

-- Move the current tab backward / forward.
rex.bind(NAV .. "+i", "client.tab.move", { direction = "backward" })
rex.bind(NAV .. "+o", "client.tab.move", { direction = "forward" })

-- Rename.
rex.bind(NAV .. "+r", "client.tab.rename")
rex.bind(NAV .. "+shift+r", "session.rename")

-- Scratch pane: one persistent floating shell per tab, toggled with cmd+z.
-- First press creates it; later presses hide it (minimize) or bring it back,
-- so its shell and history survive between uses.
local SCRATCH = "scratch"

rex.action({
  name = "scratch_toggle",
  title = "Toggle Scratch Pane",
  run = function(ctx)
    local view = rex.session.view({})
    local window
    for _, w in ipairs(view.windows) do
      if w.window_id == view.active_window_id then window = w end
    end
    if not window then return end

    for _, layer in ipairs(window.layers or {}) do
      for _, b in ipairs(layer.blocks or {}) do
        if b.label == SCRATCH then
          local hidden = layer.state == "minimized"
          if hidden or window.focused_block_id ~= b.block_id then
            rex.session.set_layer_state({ layer_id = layer.layer_id, state = "normal", focus = true })
          else
            rex.session.set_layer_state({ layer_id = layer.layer_id, state = "minimized" })
          end
          return
        end
      end
    end

    rex.session.new_layer({
      window_id = window.window_id,
      bounds = { 0.1, 0.1, 0.8, 0.8 },
      layout = rex.layout.block({ flavor = "com.superlogical.terminal.shell", label = SCRATCH }),
      focus = true,
    })
  end,
})

rex.bind("cmd+z", "scratch_toggle")

-- Agent tab: ctrl+cmd+t opens a new tab with claude on the left and a shell on the
-- right, both in the directory of the focused pane's foreground process.
local TERMINAL = "com.superlogical.terminal"
local SHELL = "com.superlogical.terminal.shell"

local function focused_cwd(block_id)
  if not block_id then return nil end
  local p = rex.block.call(TERMINAL, "process", { block_id = block_id })
  if p and p.foreground and p.foreground.cwd then return p.foreground.cwd end
  local d = rex.block.call(TERMINAL, "pwd", { block_id = block_id })
  if d and d.pwd then
    return (d.pwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(h)
      return string.char(tonumber(h, 16))
    end))
  end
end

rex.action({
  name = "agent_tab",
  title = "New Agent Tab",
  description = "New tab: claude on the left, a shell on the right, in the focused pane's directory.",
  run = function(ctx)
    local cwd = focused_cwd(ctx.block_id) or os.getenv("HOME")
    local w, err = rex.session.new_window({
      focus = true,
      layout = rex.layout.horizontal(0.5,
        rex.layout.block({ flavor = SHELL, options = { cwd = cwd, command = { "claude" } } }),
        rex.layout.block({ flavor = SHELL, options = { cwd = cwd } })),
    })
    if err ~= nil then error(err, 0) end
    -- focus = true only moves the server's active tab; Rex.app keeps its own
    -- tab selection, so ask the app that pressed the key to show the new tab.
    -- (pcall: run from the CLI there may be no client to ask.)
    local queued = pcall(rex.client.queue, "session.select",
      { session_id = ctx.session_id, window_id = w.window_id })
    return { window_id = w.window_id, block_ids = w.block_ids, cwd = cwd, selected = queued }
  end,
})

rex.bind("ctrl+cmd+t", "agent_tab")
-- rex-tab-status: begin (managed by install.sh)
require("tab-status")
rex.bind("ctrl+cmd+u", "tab_seen_toggle")
-- rex-tab-status: end
