local parsers = { "go", "lua", "luadoc", "printf", "python", "vim", "vimdoc" }
local directory = vim.fn.stdpath "data" .. "/treesitter"
local timeout = 300000
local unavailable = {}

local function missing_parsers()
    local installed = require("nvim-treesitter").get_installed "parsers"

    return vim.tbl_filter(function(lang)
        return not vim.list_contains(installed, lang) or not vim.uv.fs_stat(directory .. "/queries/" .. lang)
    end, parsers)
end

local function install(args)
    local ts = require "nvim-treesitter"
    local missing = missing_parsers()

    if #missing > 0 then
        -- A parser without its queries also counts as installed upstream.
        local success = ts.install(missing, { force = true }):wait(timeout)
        assert(success, "Treesitter parser installation failed. See :TSLog")
    end

    unavailable = {}

    if args.bang then
        assert(ts.update(parsers):wait(timeout), "Treesitter parser update failed. See :TSLog")
    end
end

local function attach(args)
    local buf = args.buf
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

local function setup()
    local ts = require "nvim-treesitter"
    if not ts.install then
        vim.notify("Run :Lazy restore and restart Neovim to upgrade Treesitter", vim.log.levels.WARN)
        return
    end

    ts.setup { install_dir = directory }
    vim.api.nvim_create_user_command("TSInstallConfigured", install, {
        bang = true,
        desc = "Install missing parsers and optionally update existing ones",
    })

    -- Finish migration before FileType can cache a parser from the old plugin directory.
    if #vim.api.nvim_list_uis() > 0 then
        local ok = pcall(vim.cmd.TSInstallConfigured, { mods = { silent = true } })
        if not ok then
            unavailable = missing_parsers()
            local message = "Could not install Treesitter parsers: " .. table.concat(unavailable, ", ")

            vim.schedule(function()
                vim.notify(message .. ". See :TSLog", vim.log.levels.ERROR)
            end)
        end
    end

    vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
        callback = attach,
    })
end

return {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = #vim.api.nvim_list_uis() > 0 and ":TSUpdate",
    config = setup,
}
