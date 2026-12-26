return {
    "mfussenegger/nvim-lint",
    ft = { "python", "vue" },
    config = function()
        local lint = require "lint"
        lint.linters_by_ft = {
            vue = { "eslint_d" },
            python = { "ruff" },
        }

        vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
            group = vim.api.nvim_create_augroup("user_lint", { clear = true }),
            callback = function()
                if vim.bo.buftype ~= "" or not lint.linters_by_ft[vim.bo.filetype] then
                    return
                end

                -- Skip missing tools during automatic linting. Manual runs still report errors.
                lint.try_lint(nil, {
                    filter = function(linter)
                        local cmd = type(linter.cmd) == "function" and linter.cmd() or linter.cmd
                        return vim.fn.executable(cmd) == 1
                    end,
                })
            end,
        })

        vim.keymap.set("n", "<leader>li", function()
            lint.try_lint()
        end, { desc = "lint current file" })
    end,
}
