-- Run without the user's config: nvim --headless -u NONE -i NONE -l tests/bootstrap.lua
local root = vim.fn.tempname()
local upstream = root .. "/upstream"
vim.env.XDG_CONFIG_HOME = root .. "/config"
vim.env.XDG_DATA_HOME = root .. "/data"
vim.env.GIT_CONFIG_GLOBAL = "/dev/null"
vim.env.GIT_CONFIG_NOSYSTEM = "1"
vim.env.GIT_ALLOW_PROTOCOL = "file"
vim.env.GIT_CONFIG_COUNT = "1"
vim.env.GIT_CONFIG_KEY_0 = "url." .. vim.uri_from_fname(upstream) .. ".insteadOf"
vim.env.GIT_CONFIG_VALUE_0 = "https://github.com/folke/lazy.nvim.git"
local config = vim.fn.stdpath "config"
local data = vim.fn.stdpath "data"
assert(vim.startswith(config, root .. "/") and vim.startswith(data, root .. "/"))
vim.fn.mkdir(config, "p")
vim.fn.mkdir(upstream .. "/lua", "p")
vim.opt.rtp:prepend(vim.fn.getcwd())

local function git(...)
    local output = vim.fn.system { "git", "-C", upstream, ... }
    assert(vim.v.shell_error == 0, output)
    return vim.trim(output)
end

local function revision(name)
    local code = ("return { setup = function() vim.g.bootstrap = %q end }"):format(name)
    vim.fn.writefile({ code }, upstream .. "/lua/lazy.lua")
    git("add", "lua/lazy.lua")
    git("-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid", "commit", "-qm", name)
    return git("rev-parse", "HEAD")
end

local lockfile = config .. "/lazy-lock.json"
local function pin(commit)
    vim.fn.writefile({ vim.json.encode { ["lazy.nvim"] = { commit = commit } } }, lockfile)
end

git("init", "--template=", "-b", "stable")
local wanted = revision "pinned"
revision "newer stable"
pin(string.rep("0", 40))
local ok, err = pcall(dofile, "init.lua")
assert(not ok and tostring(err):find "Failed to bootstrap", tostring(err))
assert(#vim.fn.glob(data .. "/lazy/lazy.nvim*", false, true) == 0, "failed checkout was published")
pin(wanted)
dofile "init.lua"
assert(vim.g.bootstrap == "pinned", "retry loaded stable instead of the pin")

-- Reproduce Lazy's event order, including the lock write after LazyRestore.
local options = { lockfile = lockfile }
local cache = { _loaded = false }
package.loaded["lazy.core.config"] = { options = options }
package.loaded["lazy.manage.lock"] = cache
local function event(name)
    vim.api.nvim_exec_autocmds("User", { pattern = name })
end

for _, action in ipairs { "LazyInstall", "LazyRestore", "LazyRestore" } do
    event(action .. "Pre")
    assert(options.lockfile ~= lockfile and not cache._loaded, "stale lock before " .. action)
    assert(vim.fn.readfile(options.lockfile)[1]:find(wanted), "lost pin before " .. action)
    event(action)
    vim.wait(10)
    vim.fn.writefile({ "{}" }, options.lockfile)
    cache._loaded = true
    if action == "LazyInstall" then
        event "LazyDone"
    end
end
event "LazyUpdatePre"
assert(options.lockfile == lockfile and not cache._loaded, "explicit updates must use the original lockfile")
assert(vim.fn.readfile(lockfile)[1]:find(wanted), "install or restore overwrote the desired revision")

-- An ordinary headless invocation has no reason to contact parser repositories.
local calls = {}
local function task(action)
    return function(languages)
        assert(vim.list_contains(languages, "vim"))
        return {
            wait = function()
                table.insert(calls, action)
                return true
            end,
        }
    end
end
package.loaded["nvim-treesitter"] = {
    setup = function() end,
    get_installed = function()
        return {}
    end,
    install = task "install",
    update = task "update",
}
local setup = require("plugins.ui.treesitter").config
vim.env.MACBOOK_NIX_NVIM_INSTALL = nil
setup()
assert(#calls == 0, "ordinary headless startup waited for parsers")
vim.env.MACBOOK_NIX_NVIM_INSTALL = "1"
vim.env.MACBOOK_NIX_NVIM_ACTION = "update-parsers"
setup()
assert(vim.deep_equal(calls, { "install", "update" }), "installer did not wait for parsers")
vim.fn.delete(root, "rf")
io.stdout:write "Passed bootstrap, lockfile and parser checks\n"
