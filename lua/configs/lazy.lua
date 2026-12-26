local lockfile = vim.fn.stdpath "config" .. "/lazy-lock.json"
if vim.env.MACBOOK_NIX_NVIM_INSTALL == "1" then
    -- Lazy.install rewrites the lock with the locally installed revisions.
    -- Keep the checkout intact when macbook-nix installs only missing plugins.
    local temporary = vim.fn.tempname()
    if vim.fn.filereadable(lockfile) == 1 then
        assert(vim.uv.fs_copyfile(lockfile, temporary))
    end
    lockfile = temporary
end

return {
    lockfile = lockfile,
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
