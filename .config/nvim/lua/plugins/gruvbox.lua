return {
    -- add gruvbox
    -- transparent_mode: draw no background so Rex's transparent theme shows through.
    { "ellisonleao/gruvbox.nvim", opts = { transparent_mode = true } },

    -- Pinned to gruvbox dark: Rex is always dark, regardless of macOS appearance.
    {
        "LazyVim/LazyVim",
        opts = {
            colorscheme = function()
                vim.o.background = "dark"
                vim.cmd.colorscheme("gruvbox")
            end,
        },
    },
}
