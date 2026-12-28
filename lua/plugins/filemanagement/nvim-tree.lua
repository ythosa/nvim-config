local config = {
    on_attach = function(bufnr)
        local api = require "nvim-tree.api"

        api.map.on_attach.default(bufnr)

        local function search(picker)
            local node = api.tree.get_node_under_cursor()
            if not node then
                return
            end

            local path = node.absolute_path
            local dir = vim.fn.isdirectory(path) == 1 and path or vim.fs.dirname(path)

            require("telescope.builtin")[picker] { cwd = dir, prompt_title = "Search in " .. dir }
        end

        vim.keymap.set("n", "<leader>fft", function()
            search "find_files"
        end, { buffer = bufnr, desc = "find files in selected directory" })

        vim.keymap.set("n", "<leader>fwt", function()
            search "live_grep"
        end, { buffer = bufnr, desc = "search text in selected directory" })
    end,
    filters = {
        enable = false,
        dotfiles = false,
    },
    disable_netrw = true,
    hijack_netrw = false,
    hijack_cursor = true,
    sync_root_with_cwd = true,
    update_focused_file = {
        enable = true,
        update_root = { enable = false },
    },
    view = {
        width = 50,
        preserve_window_proportions = true,
    },
    renderer = {
        root_folder_label = false,
        highlight_git = "name",
        indent_markers = { enable = true },
        icons = {
            glyphs = {
                default = "󰈚",
                folder = {
                    default = "",
                    empty = "",
                    empty_open = "",
                    open = "",
                    symlink = "",
                },
                git = { unmerged = "" },
            },
        },
    },
}

return {
    "nvim-tree/nvim-tree.lua",
    lazy = false,
    opts = config,
}
