-- Rust, configured directly with rustaceanvim (replaces LazyVim's lang.rust extra,
-- so there are no hidden rust-analyzer defaults like `allFeatures`).
return {
    {
        "mrcjkb/rustaceanvim",
        lazy = false, -- rustaceanvim lazy-loads itself on rust buffers
        init = function()
            vim.g.rustaceanvim = {
                server = {
                    on_attach = function(_, bufnr)
                        local map = function(lhs, cmd, desc)
                            vim.keymap.set("n", lhs, function()
                                vim.cmd.RustLsp(cmd)
                            end, { desc = desc, buffer = bufnr })
                        end
                        map("<leader>ce", "expandMacro", "Rust Expand Macro")
                        map("<leader>dr", "debuggables", "Rust Debuggables")
                    end,
                    default_settings = {
                        ["rust-analyzer"] = {
                            -- Default features only, so rust-analyzer's `cargo check` matches
                            -- terminal cargo/nextest and reuses the shared target dir.
                            cargo = {
                                buildScripts = { enable = true },
                            },
                            procMacro = { enable = true },
                            -- Find-references skips test functions and `use` lines. To see them:
                            -- `:RustAnalyzer config { references = { excludeTests = false } }`
                            references = {
                                excludeTests = true,
                                excludeImports = true,
                            },
                            -- `cargo check` on save (clippy is much slower on turbopuffer).
                            checkOnSave = true,
                            files = {
                                exclude = { ".direnv", ".git", ".jj", ".github", "node_modules", "target", ".venv" },
                                -- Avoid "Roots Scanned" hangs: rust-lang/rust-analyzer#12613
                                watcher = "client",
                            },
                        },
                    },
                },
            }
        end,
    },

    -- Run Rust tests through neotest (<leader>t...).
    {
        "nvim-neotest/neotest",
        optional = true,
        opts = { adapters = { ["rustaceanvim.neotest"] = {} } },
    },

    -- Completion, hover and code actions in Cargo.toml.
    {
        "Saecki/crates.nvim",
        event = { "BufRead Cargo.toml" },
        opts = {
            completion = { crates = { enabled = true } },
            lsp = { enabled = true, actions = true, completion = true, hover = true },
        },
    },

    {
        "nvim-treesitter/nvim-treesitter",
        opts = { ensure_installed = { "rust", "ron" } },
    },

    -- rustaceanvim owns rust-analyzer; never let lspconfig start a second copy.
    {
        "neovim/nvim-lspconfig",
        opts = { servers = { rust_analyzer = { enabled = false } } },
    },
}
