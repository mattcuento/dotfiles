return {
    -- add gruvbox
    -- transparent_mode: draw no background so Rex's transparent theme shows through.
    { "ellisonleao/gruvbox.nvim", opts = { transparent_mode = true } },

    {
        "cormacrelf/dark-notify",
        lazy = false,
        priority = 900,
        dependencies = { "ellisonleao/gruvbox.nvim" },
        config = function()
            require("dark_notify").run({
                schemes = {
                    dark = {
                        colorscheme = "gruvbox",
                        background = "dark",
                    },
                    light = {
                        colorscheme = "gruvbox",
                        background = "light",
                    },
                },
            })
        end,
    },

    -- Configure LazyVim to load gruvbox
    {
        "LazyVim/LazyVim",
        opts = {
            colorscheme = "gruvbox",
        },
    },
}
