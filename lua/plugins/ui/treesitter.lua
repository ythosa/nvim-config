local parsers = { "go", "lua", "luadoc", "printf", "python", "vim", "vimdoc" }

local function attach(buf, languages)
    local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
    if not lang or (languages and not vim.list_contains(languages, lang)) or not vim.treesitter.language.add(lang) then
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
    lazy = false,
    build = ":TSUpdate",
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
        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
            callback = function(args)
                attach(args.buf)
            end,
        })

        -- A partial install can leave only the parser or only its queries on disk.
        local installed = ts.get_installed "parsers"
        local missing = vim.tbl_filter(function(lang)
            return not vim.list_contains(installed, lang) or not vim.uv.fs_stat(dir .. "/queries/" .. lang)
        end, parsers)
        if #missing == 0 then
            return
        end

        local install = ts.install(missing, { force = true })
        local failure = "Treesitter parser installation failed. See :TSLog"
        if #vim.api.nvim_list_uis() == 0 then
            assert(install:wait(300000), failure)
            return
        end

        install:await(vim.schedule_wrap(function(err, success)
            if err or not success then
                vim.notify(failure, vim.log.levels.ERROR)
            end
            -- A source file may already be open when its parser finishes installing.
            for _, buf in ipairs(vim.api.nvim_list_bufs()) do
                if vim.api.nvim_buf_is_loaded(buf) then
                    attach(buf, missing)
                end
            end
        end))
    end,
}
