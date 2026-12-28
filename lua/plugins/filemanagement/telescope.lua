local function directory_command()
    for _, fd in ipairs { "fd", "fdfind" } do
        if vim.fn.executable(fd) == 1 then
            return { fd, "--type", "d", "--color", "never", "--no-ignore", "--exclude", ".git" }
        end
    end

    if vim.fn.has "win32" == 0 and vim.fn.executable "find" == 1 then
        return { "find", ".", "-name", ".git", "-prune", "-o", "-type", "d", "-print" }
    end
end

local function in_directory(search)
    local builtin = require "telescope.builtin"
    local state = require "telescope.actions.state"

    local command = directory_command()
    if not command then
        vim.notify("Directory search requires fd, fdfind or Unix find", vim.log.levels.ERROR)
        return
    end

    local function select(buf)
        local entries = state.get_current_picker(buf):get_multi_selection()
        if #entries == 0 then
            entries = { state.get_selected_entry() }
        end

        if #entries == 0 then
            return
        end

        local dirs = vim.tbl_map(function(entry)
            return vim.fs.abspath(entry.value)
        end, entries)

        require("telescope.actions").close(buf)
        builtin[search] { search_dirs = dirs }
    end

    builtin.find_files {
        prompt_title = "Select a Directory",
        find_command = command,
        previewer = false,
        attach_mappings = function()
            require("telescope.actions.set").select:replace(select)

            return true
        end,
    }
end

return {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = { "Telescope", "GrepInDirectory", "FileInDirectory" },
    keys = {
        { "<leader>fd", "<cmd>GrepInDirectory<CR>", desc = "search text in a selected directory" },
        { "<leader>pd", "<cmd>FileInDirectory<CR>", desc = "search files in a selected directory" },
    },
    opts = function()
        local telescope_config = require "telescope.config"
        local vimgrep_arguments = { unpack(telescope_config.values.vimgrep_arguments) }

        vim.list_extend(vimgrep_arguments, { "--hidden", "--glob", "!.git" })

        return {
            defaults = {
                vimgrep_arguments = vimgrep_arguments,
                prompt_prefix = "   ",
                selection_caret = " ",
                entry_prefix = " ",
                sorting_strategy = "ascending",
                layout_config = {
                    horizontal = {
                        prompt_position = "top",
                        preview_width = 0.55,
                    },
                    width = 0.87,
                    height = 0.80,
                },
                mappings = {
                    n = { ["q"] = require("telescope.actions").close },
                },
            },
            pickers = {
                find_files = {
                    hidden = true,
                    -- Telescope appends flags and search directories to this list in place.
                    find_command = function()
                        return { "rg", "--files", "--color", "never", "--glob", "!.git" }
                    end,
                },
            },
        }
    end,
    config = function(_, opts)
        require("telescope").setup(opts)

        vim.api.nvim_create_user_command("GrepInDirectory", function()
            in_directory "live_grep"
        end, { desc = "Search text in selected directories" })

        vim.api.nvim_create_user_command("FileInDirectory", function()
            in_directory "find_files"
        end, { desc = "Find files in selected directories" })
    end,
}
