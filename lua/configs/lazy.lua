local lockfile = vim.fn.stdpath "config" .. "/lazy-lock.json"
local started = false

-- Lazy writes every installed revision back, even after a partial restore.
-- Protect the source pins during bootstrap and restore. Explicit updates still persist.
local function select_lockfile(event)
    local options = require("lazy.core.config").options
    -- LazyRestore fires before the write. Switch back only on the next operation.
    if options.lockfile ~= lockfile then
        options.lockfile = lockfile
        -- A retry in this process must reload the pins, not the rewritten table.
        require("lazy.manage.lock")._loaded = false
    end
    if event.match == "LazyDone" then
        started = true
    end
    local bootstrap = event.match == "LazyInstallPre" and (not started or vim.env.MACBOOK_NIX_NVIM_INSTALL == "1")
    if bootstrap or event.match == "LazyRestorePre" then
        local temporary = vim.fn.tempname()
        if vim.fn.filereadable(lockfile) == 1 then
            assert(vim.uv.fs_copyfile(lockfile, temporary))
        end
        options.lockfile = temporary
    end
end

vim.api.nvim_create_autocmd("User", {
    pattern = { "LazyInstallPre", "LazyRestorePre", "LazyUpdatePre", "LazyCleanPre", "LazyDone" },
    callback = select_lockfile,
})

return {
    lockfile = lockfile,
    -- Streamed process output bypasses Lazy's task error tracking in headless mode.
    headless = { process = false },
    defaults = { lazy = true },

    ui = {
        icons = {
            ft = "",
            lazy = "󰂠 ",
            loaded = "",
            not_loaded = "",
        },
    },

    performance = {
        rtp = {
            disabled_plugins = {
                "2html_plugin",
                "tohtml",
                "getscript",
                "getscriptPlugin",
                "gzip",
                "logipat",
                "netrw",
                "netrwPlugin",
                "netrwSettings",
                "netrwFileHandlers",
                "matchit",
                "tar",
                "tarPlugin",
                "rrhelper",
                "spellfile_plugin",
                "vimball",
                "vimballPlugin",
                "zip",
                "zipPlugin",
                "tutor",
                "rplugin",
                "syntax",
                "synmenu",
                "optwin",
                "compiler",
                "bugreport",
                "ftplugin",
            },
        },
    },
}
