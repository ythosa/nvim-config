return {
    "akinsho/toggleterm.nvim",
    version = "*",
    keys = { { [[<C-\>]], mode = { "n", "i" } } },
    cmd = {
        "ToggleTerm",
        "ToggleTermToggleAll",
        "ToggleTermSendCurrentLine",
        "ToggleTermSendVisualLines",
        "ToggleTermSendVisualSelection",
        "ToggleTermSetName",
        "TermSelect",
        "TermExec",
    },
    opts = {
        size = 20,
        open_mapping = [[<C-\>]],
        direction = "float",
        float_opts = {
            border = "rounded",
            title_pos = "center",
            winblend = 10,
            width = function()
                return math.min(800, math.floor(vim.o.columns * 0.7))
            end,
            height = function()
                return math.min(600, math.floor(vim.o.lines * 0.7))
            end,
        },
        highlights = {
            FloatBorder = { guifg = "#89B4FA" },
        },
        on_open = function(term)
            vim.wo[term.window].statuscolumn = ""

            if term.direction == "float" and not term.display_name then
                -- ToggleTerm identifies terminals by buffer name. Only change the window title.
                term.display_name = "  Terminal #" .. term.id .. " "

                vim.api.nvim_win_set_config(term.window, { title = term.display_name, title_pos = "center" })
            end
        end,
    },
}
