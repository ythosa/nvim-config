local map = vim.keymap.set

-- common
map("n", ";", ":", { desc = "CMD enter command mode" })

map("i", "<C-e>", "<End>", { desc = "move end of line" })
map("i", "<C-h>", "<Left>", { desc = "move left" })
map("i", "<C-l>", "<Right>", { desc = "move right" })
map("i", "<C-j>", "<Down>", { desc = "move down" })
map("i", "<C-k>", "<Up>", { desc = "move up" })

map("n", "<C-h>", "<C-w>h", { desc = "switch window left" })
map("n", "<C-l>", "<C-w>l", { desc = "switch window right" })
map("n", "<C-j>", "<C-w>j", { desc = "switch window down" })
map("n", "<C-k>", "<C-w>k", { desc = "switch window up" })

-- Prefer a visible hover/signature window without making scrolling depend on plugin load order.
local function scroll(key, delta, page)
    map("n", key, function()
        if not require("noice.lsp").scroll(delta) then
            require("neoscroll")[page] { duration = 450 }
        end
    end, { desc = "scroll documentation or page" })

    map({ "i", "s" }, key, function()
        if require("noice.lsp").scroll(delta) then
            return ""
        end

        if key == "<C-b>" and vim.fn.mode() == "i" then
            return "<Esc>^i"
        end

        return key
    end, { expr = true, desc = "scroll documentation" })
end

scroll("<C-b>", -4, "ctrl_b")
scroll("<C-f>", 4, "ctrl_f")

map("n", "<Esc>", "<cmd>noh<CR>", { desc = "general clear highlights" })

map("n", "<C-s>", "<cmd>w<CR>", { desc = "general save file" })
map("n", "<C-c>", "<cmd>%y+<CR>", { desc = "general copy whole file" })

map("n", "<leader>n", "<cmd>set nu!<CR>", { desc = "toggle line number" })
map("n", "<leader>rn", "<cmd>set rnu!<CR>", { desc = "toggle relative number" })
map("n", "<leader>ch", "<cmd>WhichKey<CR>", { desc = "show keybindings" })

-- formatting
map("n", "<leader>fm", function()
    require("conform").format()
end, { desc = "general format file" })

-- global lsp mappings
map("n", "<leader>ds", vim.diagnostic.setloclist, { desc = "LSP diagnostic loclist" })
map("n", "<leader>se", function()
    vim.diagnostic.open_float()
end, { desc = "show error diagnostic" })
map("n", "<leader>tdd", function()
    vim.diagnostic.config { virtual_text = not vim.diagnostic.config().virtual_text }
end, { desc = "toggle inline diagnostics" })

-- bufferline
map("n", "<tab>", function()
    require("bufferline").cycle(1)
end, { desc = "buffer goto next" })
map("n", "<S-tab>", function()
    require("bufferline").cycle(-1)
end, { desc = "buffer goto prev" })
map("n", "<leader>x", function()
    Snacks.bufdelete()
end, { desc = "close buffer" })
map("n", "<leader>bc", "<cmd>BufferLineCloseOthers<CR>", { desc = "close other buffers" })

-- comment
map("n", "<leader>/", "gcc", { desc = "toggle comment", remap = true })
map("v", "<leader>/", "gc", { desc = "toggle comment", remap = true })

-- nvimtree
map("n", "<C-n>", "<cmd>NvimTreeToggle<CR>", { desc = "nvimtree toggle window" })
map("n", "<leader>e", "<cmd>NvimTreeFocus<CR>", { desc = "nvimtree focus window" })

-- telescope
map("n", "<leader>fw", "<cmd>Telescope live_grep<CR>", { desc = "telescope live grep" })
map("n", "<leader>fb", "<cmd>Telescope buffers<CR>", { desc = "telescope find buffers" })
map("n", "<leader>fh", "<cmd>Telescope help_tags<CR>", { desc = "telescope help page" })
map("n", "<leader>ma", "<cmd>Telescope marks<CR>", { desc = "telescope find marks" })
map("n", "<leader>fo", "<cmd>Telescope oldfiles<CR>", { desc = "telescope find oldfiles" })
map("n", "<leader>fz", "<cmd>Telescope current_buffer_fuzzy_find<CR>", { desc = "telescope find in current buffer" })
map("n", "<leader>cm", "<cmd>Telescope git_commits<CR>", { desc = "telescope git commits" })
map("n", "<leader>gt", "<cmd>Telescope git_status<CR>", { desc = "telescope git status" })
map("n", "<leader>fe", "<cmd>Telescope diagnostics<CR>", { desc = "telescope diagnostics" })

map("n", "<leader>ff", "<cmd>Telescope find_files<CR>", { desc = "telescope find files" })
map(
    "n",
    "<leader>fa",
    "<cmd>Telescope find_files follow=true no_ignore=true<CR>",
    { desc = "telescope find all files" }
)

-- terminal
map("t", "<C-x>", "<C-\\><C-N>", { desc = "terminal escape terminal mode" })

-- splits
map("n", "<leader>h", "<cmd>split<CR>", { desc = "split window horizontally" })
map("n", "<leader>v", "<cmd>vsplit<CR>", { desc = "split window vertically" })

-- whichkey
map("n", "<leader>wK", "<cmd>WhichKey <CR>", { desc = "whichkey all keymaps" })
map("n", "<leader>wk", function()
    local query = vim.fn.input "WhichKey: "

    vim.cmd.WhichKey { args = vim.split(query, "%s+", { trimempty = true }), magic = { bar = false } }
end, { desc = "whichkey query lookup" })

-- dap mappings
map("n", "<leader>db", "<cmd> DapToggleBreakpoint <CR>", { desc = "Dap add breakpoint line" })
map("n", "<leader>dc", "<cmd> DapContinue <CR>", { desc = "Dap continue" })
map("n", "<leader>dsi", "<cmd> DapStepInto <CR>", { desc = "Dap step into" })
map("n", "<leader>dso", "<cmd> DapStepOver <CR>", { desc = "Dap step over" })
map("n", "<leader>dst", "<cmd> DapStepOut <CR>", { desc = "Dap step out" })
map("n", "<leader>dut", function()
    require "dap"

    require("dapui").toggle()
end, { desc = "Dap toggle UI" })

-- dap-go mappings
map("n", "<leader>dgl", function()
    require("dap-go").debug_last_test()
end, { desc = "DapGo debug last test" })
map("n", "<leader>dgt", function()
    if vim.bo.filetype ~= "go" or not vim.api.nvim_buf_get_name(0):match "_test%.go$" then
        vim.notify("Place the cursor in a Go test (*_test.go)", vim.log.levels.WARN)
        return
    end

    if not vim.treesitter.get_parser(0, "go") then
        vim.notify("Go debugging requires the Go parser (:TSInstall go)", vim.log.levels.WARN)
        return
    end

    if vim.fn.executable "dlv" == 0 then
        vim.notify("Go debugging requires Delve (:MasonInstall delve)", vim.log.levels.WARN)
        return
    end

    require("dap-go").debug_test()
end, { desc = "DapGo debug test" })

-- Keep these non-recursive: completion cancellation must bypass our <C-e> mapping.
local function completion_key(key, popup, fallback)
    map("i", key, function()
        return vim.fn.pumvisible() == 1 and popup or fallback or key
    end, { expr = true, silent = true })
end

completion_key("<Esc>", "<C-e><Esc>")
completion_key("<C-c>", "<C-e><C-c>")
completion_key("<Tab>", "<C-n>")
completion_key("<S-Tab>", "<C-p>", "<BS>")

map("i", "<C-y>", function()
    if vim.fn.pumvisible() == 1 and vim.fn.complete_info({ "selected" }).selected == -1 then
        return "<C-n><C-y>"
    end

    return "<C-y>"
end, { expr = true, desc = "accept selected or first completion" })

map({ "i", "s" }, "<C-]>", function()
    vim.snippet.jump(1)
end, { desc = "jump to next snippet field" })
