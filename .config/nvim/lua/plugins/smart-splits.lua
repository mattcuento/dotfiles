-- Move and resize across Neovim splits and Rex panes as one grid.
-- Pairs with the NAV bindings in .config/rex/init.lua, which hand these keys to
-- Neovim when it is the foreground process (Rex loads its half of the backend
-- from this plugin's lazy.nvim checkout).
--   Opt+h/j/k/l        move to the split/pane in that direction
--   Opt+Shift+h/j/k/l  resize
--
-- LazyVim maps Opt+j/k (move line) too, so the maps are set on VeryLazy,
-- after LazyVim's keymaps, instead of via lazy `keys`.
local function set_keys()
    local ss = require("smart-splits")
    local modes = { "n", "t" }
    local maps = {
        { "<A-h>", ss.move_cursor_left, "Move left (split/Rex pane)" },
        { "<A-j>", ss.move_cursor_down, "Move down (split/Rex pane)" },
        { "<A-k>", ss.move_cursor_up, "Move up (split/Rex pane)" },
        { "<A-l>", ss.move_cursor_right, "Move right (split/Rex pane)" },
        { "<A-H>", ss.resize_left, "Resize left" },
        { "<A-J>", ss.resize_down, "Resize down" },
        { "<A-K>", ss.resize_up, "Resize up" },
        { "<A-L>", ss.resize_right, "Resize right" },
    }
    for _, m in ipairs(maps) do
        vim.keymap.set(modes, m[1], m[2], { desc = m[3] })
    end
end

return {
    {
        "smart-splits-nvim/smart-splits.nvim",
        version = "^3.0.0",
        lazy = false,
        dependencies = {
            { "rawnly/smart-splits-backend-rex", opts = {} },
        },
        opts = {
            mux = { backend = "smart-splits-backend-rex" },
        },
        config = function(_, opts)
            require("smart-splits").setup(opts)
            vim.api.nvim_create_autocmd("User", {
                pattern = "VeryLazy",
                once = true,
                callback = function()
                    vim.schedule(set_keys)
                end,
            })
        end,
    },
}
