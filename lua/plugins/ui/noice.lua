return {
    "folke/noice.nvim",
    event = "UIEnter",
    dependencies = { "MunifTanjim/nui.nvim" },
    opts = {
        lsp = {
            signature = { auto_open = { luasnip = false } },
        },
        routes = {
            {
                filter = {
                    event = "msg_show",
                    any = {
                        { find = "%d+L, %d+B" },
                        { find = "; after #%d+" },
                        { find = "; before #%d+" },
                    },
                },
                view = "mini",
            },
        },
        presets = {
            bottom_search = true,
            command_palette = true,
            long_message_to_split = true,
        },
    },
    keys = {
        { "<leader>sn", "", desc = "+noice" },
        {
            "<S-Enter>",
            function()
                require("noice").redirect(vim.fn.getcmdline())
            end,
            mode = "c",
            desc = "redirect command output",
        },
        { "<leader>snl", "<cmd>Noice last<CR>", desc = "last message" },
        { "<leader>snh", "<cmd>Noice history<CR>", desc = "message history" },
        { "<leader>sna", "<cmd>Noice all<CR>", desc = "all messages" },
        { "<leader>snd", "<cmd>Noice dismiss<CR>", desc = "dismiss messages" },
        { "<leader>snt", "<cmd>Noice pick<CR>", desc = "find messages" },
    },
}
