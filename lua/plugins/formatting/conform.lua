-- Xcode can provide clang-format outside PATH. Retry if the toolchain was unavailable.
local xcode_formatter
local function clang_format()
    if vim.fn.executable "clang-format" == 1 then
        return {}
    end
    if not xcode_formatter or vim.fn.executable(xcode_formatter) == 0 then
        local path = vim.fn.systemlist { "xcrun", "--find", "clang-format" }
        if vim.v.shell_error ~= 0 or not path[1] or vim.fn.executable(path[1]) == 0 then
            return {}
        end
        xcode_formatter = path[1]
    end
    return { command = xcode_formatter }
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
