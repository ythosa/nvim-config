return {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = "Telescope",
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
}
