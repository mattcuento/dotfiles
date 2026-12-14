-- tuicr review toggle: from an agent pane, open tuicr beside it on the local
-- branch (trunk -> tip). When you quit tuicr with comments (:wq / :export),
-- the review is pasted into the agent pane and submitted. Press the key again
-- to close the tuicr pane. The VCS / revset logic is in tuicr-review.sh.

local KEY       = "shift+cmd+r"
local PLACEMENT = "split"   -- split, zoomed, or tab
local RATIO     = 0.5       -- size of the split
local LABEL     = "tuicr"
local SCRIPT    = os.getenv("HOME") .. "/.config/rex/tuicr-review.sh"
local TERM      = "com.superlogical.terminal"

local function must(res, err)
  if err ~= nil then error(err, 0) end
  return res
end

local function blocks()
  return must(rex.session.list_blocks{}).blocks or {}
end

-- tuicr panes in the same tab as the pane the key was pressed in.
local function open_reviews(block_id)
  local all, win = blocks(), nil
  for _, b in ipairs(all) do
    if b.block_id == block_id then win = b.window_id end
  end
  local ids = {}
  for _, b in ipairs(all) do
    if b.label == LABEL and b.window_id == win then table.insert(ids, b.block_id) end
  end
  return ids
end

rex.action{
  name = "tuicr_review",
  title = "Toggle tuicr review",
  description = "Review this branch (trunk to tip) in tuicr beside the agent; send comments back",
  category = "tuicr",
  keywords = "diff review tuicr git jj comments agent",
  args = { placement = "string?" },
  run = function(ctx, args)
    local open = open_reviews(ctx.block_id)
    if #open > 0 then
      for _, id in ipairs(open) do
        must(rex.call("block.close", { session_id = ctx.session_id, block_id = id }))
      end
      return { closed = open }
    end

    local p = must(rex.block.call(TERM, "process", { block_id = ctx.block_id }))
    local cwd = (p.foreground or {}).cwd or (p.child or {}).cwd
    -- The shell flavor gives the script the login environment (PATH for jj/git/rex).
    local node = rex.layout.block{
      flavor = TERM .. ".shell",
      label = LABEL,
      options = { command = { SCRIPT, ctx.block_id }, cwd = cwd },
    }

    local placement = (args and args.placement) or PLACEMENT
    if placement == "tab" then
      return must(rex.session.new_window{ window_label = "review", layout = node, focus = true })
    end
    local s = must(rex.session.new_split{
      anchor_id = ctx.block_id,
      direction = "horizontal",
      side = "after",
      ratio = RATIO,
      focus = true,
      layout = node,
    })
    if placement == "zoomed" then
      must(rex.session.zoom_block{ block_id = s.block_ids[1], zoom = true })
    end
    return s
  end,
}

rex.bind(KEY, "tuicr_review")
