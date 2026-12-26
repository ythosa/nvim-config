-- Run in a fresh process with Go and gopls: nvim --headless -i NONE -c "luafile tests/go.lua"
local api = vim.api
local root = vim.fn.tempname()
local previous = vim.fn.getcwd()

local function server()
    local function clients()
        return vim.lsp.get_clients { name = "gopls", bufnr = 0 }
    end
    assert(
        vim.wait(15000, function()
            return #clients() > 0
        end),
        "gopls did not attach"
    )
    assert(#clients() == 1, "duplicate gopls clients")
    return clients()[1]
end

local function run()
    assert(vim.fn.executable "gopls" == 1 and vim.fn.executable "go" == 1, "Go and gopls are required")
    vim.fn.mkdir(root .. "/.gonvim", "p")
    vim.cmd.cd(root)
    vim.fn.writefile({ "vim.g.loaded_go_project_config = true" }, ".gonvim/init.lua")
    vim.fn.writefile({ "module example.org/editor", "", "go 1.22" }, "go.mod")
    vim.fn.writefile({ "package example", "", 'const value = "small"' }, "small.go")
    local padding = "// " .. string.rep("x", 100000)
    vim.fn.writefile({ "package example", "", "var _ = value", padding }, "large.go")

    vim.cmd.edit "small.go"
    local small, client = api.nvim_get_current_buf(), server()
    assert(not vim.g.loaded_go_project_config, "opening a Go file ran project code")
    assert(vim.bo.completefunc:find "coq", "COQ is not active")
    vim.cmd.edit "large.go"
    local large = api.nvim_get_current_buf()
    assert(server().id == client.id, "same module started a second gopls")

    local enabled = vim.lsp.semantic_tokens.is_enabled
    assert(not enabled { bufnr = large }, "oversized semantic token request")
    assert(enabled { bufnr = small }, "large buffer disabled highlighting for the whole module")
    assert(vim.treesitter.highlighter.active[large], "missing Treesitter highlighting")
    local response = client:request_sync("textDocument/definition", {
        textDocument = { uri = vim.uri_from_bufnr(large) },
        position = { line = 2, character = 9 },
    }, 10000, large)
    local location = response and response.result and response.result[1]
    assert(location and location.uri == vim.uri_from_bufnr(small), "cross-file definition failed")

    api.nvim_buf_set_lines(large, 3, -1, false, {})
    api.nvim_exec_autocmds("TextChanged", { buffer = large })
    assert(enabled { bufnr = large }, "shrinking a file did not restore highlighting")
    api.nvim_buf_set_lines(large, 3, -1, false, { padding })
    api.nvim_exec_autocmds("TextChangedI", { buffer = large })
    assert(not enabled { bufnr = large }, "expanding a file exceeded the gopls limit")

    -- The normalized buffer is smaller than the limit, but the LSP document is one byte over.
    local header = "package example\r\n\r\n//"
    local content = header .. string.rep("x", 100001 - #header - 2) .. "\r\n"
    vim.fn.writefile(vim.split(content, "\n", { plain = true }), "dos.go", "b")
    vim.cmd.edit "dos.go"
    local dos = api.nvim_get_current_buf()
    assert(server().id == client.id and vim.bo.fileformat == "dos", "CRLF fixture did not attach")
    assert(not enabled { bufnr = dos }, "CRLF escaped the gopls byte limit")
    api.nvim_buf_set_text(dos, 2, 2, 2, 3, {})
    api.nvim_exec_autocmds("TextChanged", { buffer = dos })
    assert(enabled { bufnr = dos }, "the exact 100000-byte limit must be allowed")
    vim.fn.writefile(vim.split(content:sub(1, -3) .. "x", "\n", { plain = true }), "noeol.go", "b")
    vim.cmd.edit "noeol.go"
    assert(server().id == client.id and not vim.bo.eol, "no-EOL fixture did not attach")
    assert(enabled { bufnr = 0 }, "fixendofline counted a newline that LSP did not send")

    api.nvim_set_current_buf(large)
    vim.bo.filetype = "text"
    assert(
        vim.wait(1000, function()
            return enabled { bufnr = large } and #vim.lsp.get_clients { name = "gopls", bufnr = large } == 0
        end),
        "gopls left semantic tokens disabled after detach"
    )
    assert(not vim.treesitter.highlighter.active[large], "Go highlighting survived a switch to plain text")
    api.nvim_exec_autocmds("TextChanged", { buffer = large })
    assert(enabled { bufnr = large }, "a stale Go watcher disabled tokens for plain text")
    assert(#api.nvim_get_autocmds { group = "user_go_tokens", buffer = large } == 0, "stale Go watchers")
    assert(vim.v.errmsg == "", vim.v.errmsg)
end

vim.schedule(function()
    local ok, err = xpcall(run, debug.traceback)
    vim.cmd.cd(previous)
    vim.fn.delete(root, "rf")
    if not ok then
        io.stderr:write(err .. "\n")
        vim.cmd "cquit 1"
    end
    io.stdout:write "Passed Go integration checks\n"
    vim.cmd "qa!"
end)
