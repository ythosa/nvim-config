local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"
local lockfile = vim.fn.stdpath "config" .. "/lazy-lock.json"

local function read_pins(path)
    if vim.fn.filereadable(path) == 0 then
        return {}
    end

    return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
end

local function git(...)
    local output = vim.fn.system { "git", ... }
    if vim.v.shell_error ~= 0 then
        error("Failed to bootstrap lazy.nvim: " .. output)
    end
end

local function bootstrap()
    local pin = read_pins(lockfile)["lazy.nvim"]
    local repo = "https://github.com/folke/lazy.nvim.git"

    -- Publish only a complete checkout so a failed download can be retried.
    vim.fn.mkdir(vim.fs.dirname(lazypath), "p")
    local staging = assert(vim.uv.fs_mkdtemp(lazypath .. ".XXXXXX"))

    local ok, err = pcall(function()
        git("clone", "--filter=blob:none", "--branch=stable", repo, staging)

        if pin then
            git("-C", staging, "checkout", "--detach", pin.commit)
        end

        assert(vim.uv.fs_rename(staging, lazypath))
    end)

    if not ok then
        vim.fn.delete(staging, "rf")
        error(err)
    end
end

-- Lazy records actual revisions even after a failed checkout. Redirect these
-- writes and reset only cache entries that the user hasn't changed in the UI.
local startup = true
local snapshot = vim.fn.tempname()

local function prepare_lockfile(event)
    local opts = require("lazy.core.config").options
    if opts.lockfile == snapshot then
        local actual = read_pins(snapshot)
        local cached = require("lazy.manage.lock").lock

        for name, pin in pairs(read_pins(lockfile)) do
            if vim.deep_equal(cached[name], actual[name]) then
                cached[name] = pin
            end
        end

        opts.lockfile = lockfile
    end

    local preserve = event.match == "LazyRestorePre" or (startup and event.match == "LazyInstallPre")
    if preserve and vim.fn.filereadable(lockfile) == 1 then
        assert(vim.uv.fs_copyfile(lockfile, snapshot))
        opts.lockfile = snapshot
    end
end

if not vim.uv.fs_stat(lazypath) then
    bootstrap()
end

vim.opt.rtp:prepend(lazypath)
vim.api.nvim_create_autocmd("User", {
    pattern = { "LazyInstallPre", "LazyRestorePre", "LazyUpdatePre", "LazyCleanPre" },
    callback = prepare_lockfile,
})

require("lazy").setup {
    spec = { { import = "plugins" } },
    defaults = { lazy = true },
    lockfile = lockfile,

    -- Streamed process output bypasses Lazy's task error tracking in headless mode.
    headless = { process = false },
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
            disabled_plugins = { "gzip", "matchit", "netrwPlugin", "rplugin", "tarPlugin", "tutor", "zip", "zipPlugin" },
        },
    },
}

startup = false
