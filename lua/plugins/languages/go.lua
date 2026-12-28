return {
    "ray-x/go.nvim",
    dependencies = {
        "ray-x/guihua.lua",
        "neovim/nvim-lspconfig",
        "nvim-treesitter/nvim-treesitter",
    },
    opts = {
        disable_per_project_cfg = true,
        lsp_inlay_hints = { enable = false }, -- Managed globally by Neovim.
    },
    ft = { "go", "gomod", "gowork", "gotmpl" },
}
