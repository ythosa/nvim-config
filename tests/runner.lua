-- Run after startup, with a scratch working directory and a failing exit code on errors.
return function(test)
    vim.schedule(function()
        local previous = vim.fn.getcwd()
        local root = vim.fn.tempname()

        local ok, result = xpcall(function()
            vim.fn.mkdir(root, "p")
            vim.cmd.cd(root)

            return test(vim.fn.getcwd())
        end, debug.traceback)

        vim.cmd.cd(previous)
        vim.fn.delete(root, "rf")

        if not ok then
            io.stderr:write(result .. "\n")
            vim.cmd "cquit 1"
        end

        io.stdout:write("Passed " .. result .. "\n")
        vim.cmd "qa!"
    end)
end
