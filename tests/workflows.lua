-- Run in a fresh process: nvim --headless -i NONE -c "luafile tests/workflows.lua"
local api = vim.api
local root = vim.fn.tempname()
local original_dir = vim.fn.getcwd()
local passed = 0

local function check(condition, message)
    assert(condition, message)
    passed = passed + 1
end

local function mapping(keys)
    return vim.fn.maparg(keys, "n", false, true)
end

local function buffers()
    vim.cmd.edit "draft.txt"
    local draft = api.nvim_get_current_buf()
    api.nvim_buf_set_lines(draft, 0, -1, false, { "unsaved" })
    vim.cmd.edit "other.txt"
    local other = api.nvim_get_current_buf()
    vim.cmd.edit "keep.txt"
    local keep = api.nvim_get_current_buf()

    -- Bufferline derives the list of buffers from the most recent tabline render.
    api.nvim_eval_statusline(vim.o.tabline, { use_tabline = true, maxwidth = 180 })
    local confirm = vim.fn.confirm
    vim.fn.confirm = function()
        return 3 -- Cancel
    end
    vim.cmd.BufferLineCloseOthers()
    vim.wait(50)
    vim.fn.confirm = confirm

    check(api.nvim_get_current_buf() == keep, "close others changed the active buffer")
    check(not vim.bo[other].buflisted, "close others left an unmodified buffer open")
    check(api.nvim_buf_is_loaded(draft) and vim.bo[draft].modified, "close others discarded a modified buffer")
    check(api.nvim_buf_get_lines(draft, 0, 1, false)[1] == "unsaved", "cancel changed the draft")
    api.nvim_buf_delete(draft, { force = true })

    vim.cmd.split()
    vim.cmd.edit "last.txt"
    local last = api.nvim_get_current_buf()
    vim.cmd.normal " x"
    check(not vim.bo[last].buflisted and #api.nvim_tabpage_list_wins(0) == 2, "close buffer broke the split")
    vim.cmd.only()
end

local function tree()
    check(vim.tbl_isempty(mapping " fft") and vim.tbl_isempty(mapping " fwt"), "tree mappings leaked into files")
    local builtin = require "telescope.builtin"
    local find_files, live_grep = builtin.find_files, builtin.live_grep
    local searched
    builtin.find_files = function(opts)
        searched = opts.cwd
    end
    builtin.live_grep = builtin.find_files

    local tree = require("nvim-tree.api").tree
    tree.open { path = root }
    local subdir = root .. "/folder with spaces"
    assert(vim.fn.search("folder with spaces", "w") > 0)
    mapping(" fft").callback()
    check(searched == subdir, "tree file search did not use the selected directory")
    tree.find_file { buf = subdir .. "/example.txt", focus = true }
    assert(
        vim.wait(1000, function()
            local node = tree.get_node_under_cursor()
            return node and node.name == "example.txt"
        end),
        "tree could not select the test file"
    )
    searched = nil
    mapping(" fwt").callback()
    check(searched == subdir, "tree grep did not use the file's parent directory")
    tree.close()
    builtin.find_files, builtin.live_grep = find_files, live_grep
end

local function directories()
    -- Picker confirmations otherwise append test queries to the user's history.
    require("telescope.config").values.history = false
    local state = require "telescope.actions.state"
    local actions = require "telescope.actions"
    vim.cmd.FileInDirectory()
    assert(
        vim.wait(2000, function()
            return vim.bo.filetype == "TelescopePrompt" and state.get_selected_entry() ~= nil
        end),
        "directory picker did not open"
    )
    local buf = api.nvim_get_current_buf()
    local picker = state.get_current_picker(buf)
    picker:reset_prompt "totallymissingdir"
    assert(
        vim.wait(1000, function()
            return state.get_selected_entry() == nil
        end),
        "directory filter did not clear the selection"
    )

    actions.select_default(buf)
    check(api.nvim_get_current_buf() == buf, "empty selection closed the directory picker")
    picker:reset_prompt "folder with spaces"
    assert(
        vim.wait(1000, function()
            return state.get_selected_entry() ~= nil
        end),
        "directory selection did not recover"
    )
    actions.select_default(buf)
    check(
        vim.wait(2000, function()
            local entry = state.get_selected_entry()
            return api.nvim_get_current_buf() ~= buf and entry and entry.value:match "example%.txt$"
        end),
        "file search in a directory with spaces failed"
    )
    local preview = state.get_current_picker(api.nvim_get_current_buf()).previewer
    check(
        vim.wait(2000, function()
            local buffer = preview.state and preview.state.bufnr
            return buffer
                and api.nvim_buf_is_loaded(buffer)
                and api.nvim_buf_get_lines(buffer, 0, 1, false)[1] == "example"
        end),
        "file preview did not load"
    )
    actions.close(api.nvim_get_current_buf())
end

local function diagnostics()
    local format = vim.diagnostic.config().float.format
    check(format { message = "error" } == "error", "missing diagnostic metadata printed as nil")
    check(format { message = "error", source = "go" } == "error (go)", "unexpected empty diagnostic code")
    check(format { message = "error", code = 123 } == "error (123)", "diagnostic code lost")
    check(format { message = "error", source = "go", code = 123 } == "error (go: 123)", "metadata lost")
    mapping(" tdd").callback()
    check(vim.diagnostic.config().virtual_text and not vim.diagnostic.config().virtual_lines, "duplicate diagnostics")
    mapping(" tdd").callback()
    check(not vim.diagnostic.config().virtual_text, "diagnostics toggle did not restore the default")
end

local function xcode_formatter()
    if vim.fn.has "mac" == 0 then
        return
    end
    local conform = require "conform"
    local path = vim.env.PATH
    local xcrun = root .. "/xcrun"
    vim.fn.writefile({ "#!/bin/sh", "exit 1" }, xcrun)
    vim.fn.setfperm(xcrun, "rwx------")
    vim.env.PATH = root
    local unavailable = conform.get_formatter_info "clang-format"
    vim.fn.writefile({ "#!/bin/sh", "echo /usr/bin/true" }, xcrun)
    local recovered = conform.get_formatter_info "clang-format"
    vim.fn.writefile({ "#!/bin/sh", "echo /usr/bin/false" }, xcrun)
    local switched = conform.get_formatter_info "clang-format"
    vim.env.PATH = path
    check(not unavailable.available, "unexpected clang-format in an empty toolchain")
    check(recovered.available and recovered.command == "/usr/bin/true", "Xcode lookup did not recover")
    check(switched.available and switched.command == "/usr/bin/false", "still using the previous Xcode")
end

local function run()
    check(vim.v.errmsg == "", "startup error: " .. vim.v.errmsg)
    vim.o.columns = 180
    vim.o.lines = 42
    vim.fn.mkdir(root .. "/folder with spaces", "p")
    root = assert(vim.uv.fs_realpath(root))
    vim.fn.writefile({ "example" }, root .. "/folder with spaces/example.txt")
    vim.cmd.cd(root)
    buffers()
    check(vim.treesitter.query.get("vim", "context"), "Vim parser and context queries are incompatible")
    tree()
    directories()
    diagnostics()
    xcode_formatter()
    check(vim.fn.exists ":MasonLog" == 2, "MasonLog requires opening Mason first")
    require "dap"
    check(vim.fn.exists ":DapVirtualTextToggle" == 2, "DAP virtual text was not initialized")
    check(vim.v.errmsg == "", vim.v.errmsg)
end

vim.schedule(function()
    local ok, err = xpcall(run, debug.traceback)
    vim.cmd.cd(original_dir)
    vim.fn.delete(root, "rf")
    if not ok then
        io.stderr:write(err .. "\n")
        vim.cmd "cquit 1"
    end
    io.stdout:write(string.format("Passed %d workflow checks\n", passed))
    vim.cmd "qa!"
end)
