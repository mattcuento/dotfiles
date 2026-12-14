return {
    -- add gruvbox
    -- transparent_mode: draw no background so Rex's transparent theme shows through.
    { "ellisonleao/gruvbox.nvim", opts = { transparent_mode = true } },

    -- Pinned to gruvbox dark: Rex is always dark, regardless of macOS appearance.
    -- Under neorex, use neorex's colorscheme instead: it uses only the terminal's
    -- 16 palette colors, so Neovim takes on Rex's theme and matches Rex's
    -- palette pickers. neorex sets 'background' from Rex's light/dark mode.
    {
        "LazyVim/LazyVim",
        opts = {
            colorscheme = function()
                if vim.g.neorex then
                    vim.cmd.colorscheme("neorex")
                    return
                end
                vim.o.background = "dark"
                vim.cmd.colorscheme("gruvbox")
            end,
        },
    },
}
