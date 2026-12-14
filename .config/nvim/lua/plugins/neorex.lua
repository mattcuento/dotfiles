-- Under neorex, ask questions and pick from lists in Rex's command palette
-- instead of in a pane. Outside neorex this file adds nothing.
--
-- Needs neorex's prompt action loaded in Rex (the dofile line at the end of
-- .config/rex/init.lua) and neorex's runtime kept on 'runtimepath'
-- (performance.rtp.paths in lua/config/lazy.lua).
--
-- Moved to Rex: vim.ui.select/input (code actions, rename, ...), files,
-- buffers, recent, grep, LSP locations and symbols, diagnostics, and the list
-- pickers. Rex's palette can't preview or search as you type, so grep asks for
-- the query first, then lists matches. Pickers neorex doesn't have (help,
-- keymaps, highlights, undo, todo, projects, visual-selection grep, ...) stay
-- on snacks.
if not vim.g.neorex then
    return {}
end

vim.g.neorex_config = { ui = { select = "rex", input = "rex" } }

-- Additions to the neorex colorscheme. Colors are palette indices (ctermfg
-- only), like the rest of the scheme, so they follow Rex's theme.
--   PmenuSel: the scheme draws the selected completion item in reverse video,
--     a glaring full-width bar on a dark theme. Use the selection color.
--   Dashboard*: the scheme has none, so the splash was all plain text. Picked
--     to echo gruvbox's dashboard colors.
local YELLOW, BLUE, MAGENTA, CYAN, GREY = 3, 4, 5, 6, 8
vim.api.nvim_create_autocmd("ColorScheme", {
    pattern = "neorex",
    callback = function()
        local hl = function(name, spec)
            vim.api.nvim_set_hl(0, name, spec)
        end
        hl("PmenuSel", { link = "Visual" })
        hl("DashboardHeader", { ctermfg = CYAN })
        hl("DashboardIcon", { ctermfg = BLUE })
        hl("DashboardDesc", { ctermfg = YELLOW })
        hl("DashboardKey", { ctermfg = MAGENTA, bold = true })
        hl("DashboardFooter", { ctermfg = GREY, italic = true })
    end,
})

local function pick(name, opts)
    return function()
        require("neorex.pick")[name](type(opts) == "function" and opts() or opts)
    end
end

-- neorex lists files from Neovim's working directory, so the Root Dir and cwd
-- file keys do the same thing. Grep can search the root.
local function root()
    return { cwd = LazyVim.root() }
end

return {
    {
        -- Match the neorex colorscheme (lua/plugins/gruvbox.lua). The theme's
        -- middle section has no background, so separator glyphs would show as
        -- stray triangles.
        "nvim-lualine/lualine.nvim",
        optional = true,
        opts = function(_, opts)
            opts.options = opts.options or {}
            opts.options.theme = "neorex"
            opts.options.section_separators = { left = "", right = "" }
        end,
    },
    {
        -- neorex opens noice's command line popup in a Rex floating pane, which
        -- has its own frame, so noice's border would draw a second box inside
        -- it. Drop noice's border (and the "Cmdline" title that lives on it).
        "folke/noice.nvim",
        optional = true,
        opts = function(_, opts)
            opts.views = vim.tbl_deep_extend("force", opts.views or {}, {
                cmdline_popup = { border = { style = "none", padding = { 0, 1 } } },
            })
            -- Hover docs and signature help are drawn inside the pane, and the
            -- neorex colorscheme gives floats no background, so without a
            -- border their text runs straight into the code beneath.
            opts.presets = opts.presets or {}
            opts.presets.lsp_doc_border = true
        end,
    },
    {
        -- blink draws its scrollbar as a one-column window at the menu's right
        -- edge, and neorex paints the thumb's color across the rest of the row
        -- (a wide gray bar beside the menu). Go without the scrollbar.
        "saghen/blink.cmp",
        optional = true,
        opts = {
            completion = {
                menu = { scrollbar = false },
                documentation = { window = { scrollbar = false } },
            },
        },
    },
    {
        "folke/snacks.nvim",
        -- stylua: ignore
        keys = {
            { "<leader><space>", pick("files"), desc = "Find Files (Rex)" },
            { "<leader>ff", pick("files"), desc = "Find Files (Rex)" },
            { "<leader>fF", pick("files"), desc = "Find Files (Rex)" },
            { "<leader>fg", pick("git_files"), desc = "Find Files (git-files, Rex)" },
            { "<leader>,", pick("buffers"), desc = "Buffers (Rex)" },
            { "<leader>fb", pick("buffers"), desc = "Buffers (Rex)" },
            { "<leader>fr", pick("recent"), desc = "Recent (Rex)" },
            { "<leader>/", pick("grep", root), desc = "Grep (Root Dir, Rex)" },
            { "<leader>sg", pick("grep", root), desc = "Grep (Root Dir, Rex)" },
            { "<leader>sG", pick("grep"), desc = "Grep (cwd, Rex)" },
            { "<leader>sw", pick("grep_word", root), desc = "Word (Root Dir, Rex)" },
            { "<leader>sW", pick("grep_word"), desc = "Word (cwd, Rex)" },
            { "<leader>sb", pick("lines"), desc = "Buffer Lines (Rex)" },
            { '<leader>s"', pick("registers"), desc = "Registers (Rex)" },
            { "<leader>s/", pick("search_history"), desc = "Search History (Rex)" },
            { "<leader>:", pick("command_history"), desc = "Command History (Rex)" },
            { "<leader>sc", pick("command_history"), desc = "Command History (Rex)" },
            { "<leader>sC", pick("commands"), desc = "Commands (Rex)" },
            { "<leader>sd", pick("diagnostics"), desc = "Diagnostics (Rex)" },
            { "<leader>sD", pick("diagnostics_buffer"), desc = "Buffer Diagnostics (Rex)" },
            { "<leader>sj", pick("jumps"), desc = "Jumps (Rex)" },
            { "<leader>sm", pick("marks"), desc = "Marks (Rex)" },
            { "<leader>sl", pick("loclist"), desc = "Location List (Rex)" },
            { "<leader>sq", pick("qflist"), desc = "Quickfix List (Rex)" },
            { "<leader>uC", pick("colorschemes"), desc = "Colorschemes (Rex)" },
        },
    },
    {
        -- LazyVim sets the LSP keys per buffer when a server attaches; these
        -- replace the snacks_picker extra's. gai/gao (call hierarchy) stay on
        -- snacks, and gD stays on lspeek.
        "neovim/nvim-lspconfig",
        opts = {
            servers = {
                ["*"] = {
                    -- stylua: ignore
                    keys = {
                        { "gd", pick("lsp_definitions"), desc = "Goto Definition (Rex)", has = "definition" },
                        { "gr", pick("lsp_references"), nowait = true, desc = "References (Rex)" },
                        { "gI", pick("lsp_implementations"), desc = "Goto Implementation (Rex)" },
                        { "gy", pick("lsp_type_definitions"), desc = "Goto T[y]pe Definition (Rex)" },
                        { "<leader>ss", pick("lsp_symbols"), desc = "LSP Symbols (Rex)", has = "documentSymbol" },
                        { "<leader>sS", pick("lsp_workspace_symbols"), desc = "LSP Workspace Symbols (Rex)", has = "workspace/symbols" },
                    },
                },
            },
        },
    },
}
