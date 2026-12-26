if vim.fn.has "nvim-0.12" == 0 then
    error "This configuration requires Neovim 0.12 or newer"
end

vim.g.mapleader = " "
require "options"

local config = require "configs.lazy"
local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
    local function git(args)
        local output = vim.fn.system(vim.list_extend({ "git" }, args))
        if vim.v.shell_error ~= 0 then
            error("Failed to bootstrap lazy.nvim: " .. output)
        end
    end

    local pin
    if vim.fn.filereadable(config.lockfile) == 1 then
        local lock = vim.json.decode(table.concat(vim.fn.readfile(config.lockfile), "\n"))
        pin = lock["lazy.nvim"] and lock["lazy.nvim"].commit
    end

    -- Only publish a complete checkout. A failed download must be retried on the next launch.
    vim.fn.mkdir(vim.fs.dirname(lazypath), "p")
    local staging = assert(vim.uv.fs_mkdtemp(lazypath .. ".XXXXXX"))
    local ok, err = pcall(function()
        local repo = "https://github.com/folke/lazy.nvim.git"
        git { "clone", "--filter=blob:none", "--branch=stable", repo, staging }
        if pin then
            git { "-C", staging, "checkout", "--detach", pin }
        end
        assert(vim.uv.fs_rename(staging, lazypath))
    end)
    if not ok then
        vim.fn.delete(staging, "rf")
        error(err)
    end
end

vim.opt.rtp:prepend(lazypath)
require("lazy").setup({
    { import = "plugins" },
}, config)

require "mappings"
