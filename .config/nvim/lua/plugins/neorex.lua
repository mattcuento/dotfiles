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
