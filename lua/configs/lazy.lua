local started = false

vim.api.nvim_create_autocmd("User", {
    pattern = { "LazyInstall", "LazyRestore", "LazyDone" },
    callback = function(event)
        if event.match == "LazyDone" then
            started = true
            return
        end
        if event.match == "LazyInstall" and started and vim.env.MACBOOK_NIX_NVIM_INSTALL ~= "1" then
            return
        end

        -- Lazy writes all actual revisions after this event, even on failure. Skip
        -- just that write. Resetting earlier loses the commit selected in the UI.
        local lock = require "lazy.manage.lock"
        local update = lock.update
        lock.update = function()
            lock.update = update
            lock._loaded = false
        end
    end,
})

return {
    lockfile = vim.fn.stdpath "config" .. "/lazy-lock.json",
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
