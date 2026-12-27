local parsers = { "go", "lua", "luadoc", "printf", "python", "vim", "vimdoc" }
local restoring = vim.env.MACBOOK_NIX_NVIM_ACTION == "restore"

local function attach(buf, unavailable)
    local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
    local active = vim.treesitter.highlighter.active[buf]
    if active and active.tree:lang() ~= lang then
        vim.treesitter.stop(buf)
    end
    if not lang or vim.list_contains(unavailable, lang) or not vim.treesitter.language.add(lang) then
        return
    end

    if vim.treesitter.query.get(lang, "highlights") then
        vim.treesitter.start(buf, lang)
    end
    if vim.treesitter.query.get(lang, "indents") then
        vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
end

return {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    -- macbook-nix loads the new plugin and updates its parsers in a fresh process.
    lazy = restoring,
    build = not restoring and ":TSUpdate",
    config = function()
        local ts = require "nvim-treesitter"
        if not ts.install then
            vim.notify(
                "Treesitter master is still installed. Run :Lazy restore and restart Neovim.",
                vim.log.levels.WARN
            )
            return
        end

        -- Keep parsers ahead of any old master-branch builds left in the plugin directory.
        local dir = vim.fn.stdpath "data" .. "/treesitter"
        ts.setup { install_dir = dir }

        local function missing_parsers()
            local installed = ts.get_installed "parsers"
            return vim.tbl_filter(function(lang)
                return not vim.list_contains(installed, lang) or not vim.uv.fs_stat(dir .. "/queries/" .. lang)
            end, parsers)
        end

        -- Neovim caches languages for the process. Finish migration before FileType
        -- can pick a legacy parser. Ordinary headless commands never download parsers.
        local interactive = #vim.api.nvim_list_uis() > 0
        local installer = vim.env.MACBOOK_NIX_NVIM_INSTALL == "1"
        local unavailable = {}
        if installer or interactive then
            local missing = missing_parsers()
            if #missing > 0 then
                -- Keep per-parser progress in :TSLog without a startup hit-enter prompt.
                local ok, installed = pcall(vim._with, { silent = interactive }, function()
                    return ts.install(missing, { force = true }):wait(300000)
                end)
                if not ok or not installed then
                    unavailable = missing_parsers()
                    local message = "Treesitter parser installation failed. See :TSLog"
                    if installer then
                        error(message)
                    end
                    vim.schedule(function()
                        vim.notify(message, vim.log.levels.ERROR)
                    end)
                end
            end
            if vim.env.MACBOOK_NIX_NVIM_ACTION == "update-parsers" then
                -- A plugin restore can change parser revisions without changing their filenames.
                assert(ts.update(parsers):wait(300000), "Treesitter parser update failed. See :TSLog")
            end
        end

        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
            callback = function(args)
                attach(args.buf, unavailable)
            end,
        })
    end,
}
