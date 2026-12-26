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

    -- Lazy restores other plugins from the lockfile, but it must be cloned first.
    local repo = "https://github.com/folke/lazy.nvim.git"
    git { "clone", "--filter=blob:none", "--branch=stable", repo, lazypath }
    if vim.fn.filereadable(config.lockfile) == 1 then
        local lock = vim.json.decode(table.concat(vim.fn.readfile(config.lockfile), "\n"))
        if lock["lazy.nvim"] then
            git { "-C", lazypath, "checkout", "--detach", lock["lazy.nvim"].commit }
        end
    end
end

vim.opt.rtp:prepend(lazypath)
require("lazy").setup({
    { import = "plugins" },
}, config)

require "mappings"
