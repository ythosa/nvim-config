-- Run after installing the config: nvim --headless -u NONE -i NONE -l tests/bootstrap.lua
local installed = vim.fn.stdpath "data" .. "/lazy"
local root = vim.fn.tempname()
local manager = root .. "/lazy.nvim"
local upstream = root .. "/example"

vim.env.XDG_CONFIG_HOME = root .. "/config"
vim.env.XDG_DATA_HOME = root .. "/data"
vim.env.XDG_STATE_HOME = root .. "/state"
vim.env.XDG_CACHE_HOME = root .. "/cache"

vim.env.GIT_CONFIG_GLOBAL = "/dev/null"
vim.env.GIT_CONFIG_NOSYSTEM = "1"
vim.env.GIT_ALLOW_PROTOCOL = "file"
vim.env.GIT_CONFIG_COUNT = "1"
vim.env.GIT_CONFIG_KEY_0 = "url." .. vim.uri_from_fname(manager) .. ".insteadOf"
vim.env.GIT_CONFIG_VALUE_0 = "https://github.com/folke/lazy.nvim.git"

local config = vim.fn.stdpath "config"
local data = vim.fn.stdpath "data"
local lockfile = config .. "/lazy-lock.json"

assert(vim.startswith(config, root .. "/") and vim.startswith(data, root .. "/"))

local function git(dir, ...)
    local result = vim.system({ "git", "-C", dir, ... }, { text = true }):wait()
    assert(result.code == 0, result.stderr)

    return vim.trim(result.stdout)
end

local function commit(dir, message)
    vim.fn.writefile({ message }, dir .. "/revision.txt")
    git(dir, "add", ".")
    git(dir, "-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid", "commit", "-qm", message)

    return git(dir, "rev-parse", "HEAD")
end

local function pin(lazy, plugin)
    local contents = vim.json.encode {
        ["lazy.nvim"] = { branch = "stable", commit = lazy },
        example = { branch = "main", commit = plugin },
    }

    vim.fn.writefile({ contents }, lockfile)

    return contents
end

-- Copy the installed Lazy sources into a local repository. No network or edits to installed plugins.
vim.fn.mkdir(manager, "p")
git(installed .. "/lazy.nvim", "checkout-index", "--all", "--prefix=" .. manager .. "/")
git(manager, "init", "--template=", "-b", "stable")

local wanted = commit(manager, "pinned")
commit(manager, "newer stable")

vim.fn.mkdir(upstream, "p")
git(upstream, "init", "--template=", "-b", "main")

local original = commit(upstream, "first")
local latest = commit(upstream, "second")

vim.fn.mkdir(config .. "/lua", "p")
local spec = ("return { { url = %q } }"):format(vim.uri_from_fname(upstream))
vim.fn.writefile({ spec }, config .. "/lua/plugins.lua")

vim.opt.rtp = { config, vim.env.VIMRUNTIME }
vim.o.loadplugins = true

pin(string.rep("0", 40), original)

local ok, err = pcall(dofile, "lua/configs/lazy.lua")

assert(not ok and tostring(err):find "Failed to bootstrap", tostring(err))
assert(#vim.fn.glob(data .. "/lazy/lazy.nvim*", false, true) == 0, "failed checkout was published")

local expected = pin(wanted, original)

dofile "lua/configs/lazy.lua"

local plugin = data .. "/lazy/example"
assert(git(data .. "/lazy/lazy.nvim", "rev-parse", "HEAD") == wanted, "retry ignored the pin")
assert(git(plugin, "rev-parse", "HEAD") == original, "automatic installation ignored the pin")
assert(vim.fn.readfile(lockfile)[1] == expected, "automatic installation rewrote the lockfile")

local lazy = require "lazy"
local opts = { plugins = { "example" }, wait = true, show = false }

-- The Lazy UI stores an explicit revision in memory immediately before a restore.
require("lazy.manage.lock").get({ name = "example" }).commit = latest:sub(1, 7)

lazy.restore(opts)

assert(git(plugin, "rev-parse", "HEAD") == latest, "restore discarded the selected revision")
assert(vim.fn.readfile(lockfile)[1] == expected, "restore replaced the original pin")

assert(vim.uv.fs_rename(upstream, upstream .. ".offline"))

lazy.restore(opts)

assert(git(plugin, "rev-parse", "HEAD") == latest, "restore unexpectedly fetched an offline plugin")
assert(vim.fn.readfile(lockfile)[1] == expected, "failed restore rewrote the lockfile")

assert(vim.uv.fs_rename(upstream .. ".offline", upstream))

lazy.restore(opts)

assert(git(plugin, "rev-parse", "HEAD") == original, "retry used the failed revision")

lazy.update(opts)

local updated = vim.json.decode(table.concat(vim.fn.readfile(lockfile), "\n"))
assert(updated.example.commit == latest, "explicit updates must write new pins")

-- A headless invocation should download parsers only on request, and report failed downloads.
local curl = root .. "/curl"
vim.fn.writefile({ "#!/bin/sh", 'echo failed >> "$XDG_DATA_HOME/downloads"', "exit 1" }, curl)
vim.fn.setfperm(curl, "rwx------")
vim.env.PATH = root
vim.opt.rtp:prepend(installed .. "/nvim-treesitter")

local treesitter = dofile "lua/plugins/ui/treesitter.lua"
treesitter.config()

local downloads = vim.env.XDG_DATA_HOME .. "/downloads"
assert(not treesitter.build, "headless restore could run the previous Treesitter build hook")
assert(vim.fn.filereadable(downloads) == 0, "ordinary headless startup waited for parsers")

local success, message = pcall(vim.cmd.TSInstallConfigured, { bang = true, mods = { silent = true } })

assert(not success and tostring(message):find "installation failed", tostring(message))
assert(#vim.fn.readfile(downloads) == 7, "the installer did not wait for all configured parsers")

vim.fn.delete(root, "rf")
io.stdout:write "Passed bootstrap, lockfile and parser checks\n"
