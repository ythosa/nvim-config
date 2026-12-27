-- Resolve the active Xcode toolchain each time. It can change during a session.
local function clang_format()
    if vim.fn.executable "clang-format" == 1 then
        return {}
    end

    local path = vim.fn.systemlist { "xcrun", "--find", "clang-format" }
    if vim.v.shell_error == 0 and path[1] and vim.fn.executable(path[1]) == 1 then
        return { command = path[1] }
    end

    return {}
end

local options = {
    formatters_by_ft = {
        lua = { "stylua" },
        css = { "prettier" },
        html = { "prettier" },
        typescript = { "prettier" },
        typescriptreact = { "prettier" },
        javascript = { "prettier" },
        javascriptreact = { "prettier" },
        go = { "goimports-reviser", "gofumpt" },
        sql = { "sqlfmt" },
        c = { "clang-format" },
        cpp = { "clang-format" },
        python = { "black" },
    },

    format_on_save = {},
    default_format_opts = {
        timeout_ms = 5000,
        lsp_format = "fallback",
    },

    formatters = {
        ["clang-format"] = vim.fn.has "mac" == 1 and clang_format or nil,
        black = {
            prepend_args = { "--fast" },
        },
    },
}

return {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    opts = options,
}
