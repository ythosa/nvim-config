return {
    "akinsho/bufferline.nvim",
    version = "*",
    event = { "BufReadPost", "BufNewFile" },
    cmd = "BufferLineCloseOthers",
    dependencies = "nvim-tree/nvim-web-devicons",
    opts = function()
        -- Bufferline defaults to bdelete! for both the close button and right-click.
        local close = require("snacks.bufdelete").delete

        return { options = { close_command = close, right_mouse_command = close } }
    end,
}
