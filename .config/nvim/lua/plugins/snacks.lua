return {
    {
        "folke/snacks.nvim",
        opts = {
            picker = {
                sources = {
                    -- `gr` lists usages only, not the declaration itself.
                    lsp_references = { include_declaration = false },
                    -- Global search is literal text, so `{`, `(`, `.` need no escaping.
                    -- <a-r> in the picker switches to regex.
                    grep = { regex = false },
                },
            },
        },
    },
}
