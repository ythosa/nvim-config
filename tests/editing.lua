-- Run in a fresh process: nvim --headless -i NONE -c "luafile tests/editing.lua"
local run = dofile "tests/runner.lua"
local api = vim.api

local function completion(keys, expected, mode)
    return { before = "tes", input = "A<Plug>(suggest)" .. keys, expected = expected, mode = mode }
end

local cases = {
    completion("<C-y>", { "testing" }),
    completion("<Tab><Tab><C-y>", { "tester" }),
    completion("<Tab><CR>", { "testing" }),
    completion("<Tab><Tab><S-Tab><CR>", { "testing" }),
    completion("<Tab><Esc>", { "tes" }, "n"),
    completion("<Tab><C-c>", { "tes" }, "n"),
    completion("<CR>", { "tes", "" }),
    completion("<BS>", { "te" }),
    { before = "{}", input = "a<CR>", expected = { "{", "", "}" } },
    { before = "()", input = "a<BS>", expected = { "" } },
    { before = '""', input = "a<BS>", expected = { "" } },
}

run(function()
    api.nvim_set_current_buf(api.nvim_create_buf(false, true))
    vim.bo.filetype = "lua"
    vim.opt.completeopt = { "menu", "menuone", "noinsert", "noselect" }
    vim.opt.shortmess:append "c"

    vim.keymap.set("i", "<Plug>(suggest)", function()
        vim.fn.complete(1, { "testing", "tester" })
        assert(vim.fn.complete_info({ "selected" }).selected == -1)
    end, { buffer = true })

    -- feedkeys exits Insert mode when it runs out of input. Capture the mode before then.
    local mode
    vim.keymap.set({ "n", "i" }, "<Plug>(capture-mode)", function()
        mode = vim.fn.mode()
    end, { buffer = true })

    for _, case in ipairs(cases) do
        mode = nil
        api.nvim_buf_set_lines(0, 0, -1, false, { case.before })
        api.nvim_win_set_cursor(0, { 1, 0 })

        api.nvim_feedkeys(vim.keycode(case.input .. "<Plug>(capture-mode)"), "xt", false)

        local lines = api.nvim_buf_get_lines(0, 0, -1, false)
        assert(vim.deep_equal(lines, case.expected), case.before .. " " .. case.input .. ": " .. vim.inspect(lines))
        assert(mode == (case.mode or "i"), case.input .. ": unexpected mode " .. tostring(mode))
    end

    local right = vim.fn.maparg("<C-l>", "i", false, true)
    local up = vim.fn.maparg("<C-k>", "i", false, true)

    assert(right.rhs == "<Right>" and up.rhs == "<Up>", "COQ must preserve cursor movement mappings")
    assert(vim.v.errmsg == "", vim.v.errmsg)

    return ("%d editing regression checks"):format(#cases)
end)
