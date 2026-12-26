return {
    "princejoogie/dir-telescope.nvim",
    dependencies = {
        "nvim-telescope/telescope.nvim",
    },
    cmd = { "GrepInDirectory", "FileInDirectory" },
    keys = {
        { "<leader>fd", "<cmd>GrepInDirectory<CR>", desc = "search text in a selected directory" },
        { "<leader>pd", "<cmd>FileInDirectory<CR>", desc = "search files in a selected directory" },
    },
    opts = function()
        local opts = {
            hidden = true,
            no_ignore = true,
            show_preview = false,
            file_ignore_patterns = { "^$" }, -- The directory job also returns a trailing empty line.
            attach_mappings = function(bufnr)
                -- dir-telescope assumes an entry exists, even after filtering out all results.
                local state = require "telescope.actions.state"
                require("telescope.actions.set").select:replace_if(function()
                    return not state.get_selected_entry()
                        and vim.tbl_isempty(state.get_current_picker(bufnr):get_multi_selection())
                end, function() end)
                return true
            end,
        }

        local fd = vim.fn.executable "fd" == 1 and "fd" or "fdfind"
        if vim.fn.executable(fd) == 1 then
            opts.find_command = function()
                return { fd, "--type", "d", "--color", "never", "--exclude", ".git" }
            end
        elseif vim.fn.has "win32" == 0 then
            opts.find_command = function(config)
                -- find already includes ignored directories and has no no_ignore option.
                config.no_ignore = nil
                return { "find", ".", "-name", ".git", "-prune", "-o", "-type", "d", "-print" }
            end
        end

        return opts
    end,
}
