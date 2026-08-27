return {
    {
        "lewis6991/gitsigns.nvim",
        opts = function(_, opts)
            local on_attach = opts.on_attach
            opts.on_attach = function(buffer)
                if on_attach and on_attach(buffer) == false then
                    return false
                end

                local function refresh_base()
                    local directory = vim.fs.dirname(vim.api.nvim_buf_get_name(buffer))
                    local branches = { "origin/HEAD", "origin/main", "origin/master", "main", "master" }
                    local function try_branch(index)
                        if not branches[index] then
                            return
                        end
                        vim.system({ "git", "-C", directory, "merge-base", "HEAD", branches[index] }, {
                            text = true,
                        }, vim.schedule_wrap(function(result)
                            if not vim.api.nvim_buf_is_loaded(buffer) then
                                return
                            end
                            if result.code ~= 0 then
                                try_branch(index + 1)
                                return
                            end
                            -- Include every commit on the branch, plus unsaved edits.
                            vim.api.nvim_buf_call(buffer, function()
                                require("gitsigns").change_base(vim.trim(result.stdout))
                            end)
                        end))
                    end
                    try_branch(1)
                end

                vim.api.nvim_create_autocmd({ "BufEnter", "FocusGained" }, {
                    group = vim.api.nvim_create_augroup("gitsigns_branch_base_" .. buffer, { clear = true }),
                    buffer = buffer,
                    callback = refresh_base,
                })
                refresh_base()
            end
        end,
    },
}
