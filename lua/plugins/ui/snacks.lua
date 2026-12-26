return {
    "folke/snacks.nvim",
    lazy = false,
    priority = 1000,
    opts = {
        dashboard = { enabled = true },
        -- Headless installers need startup errors on stderr and in v:errmsg.
        notifier = { enabled = #vim.api.nvim_list_uis() > 0 },
    },
}
