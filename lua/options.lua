local opt = vim.opt
local o = vim.o
local g = vim.g

o.laststatus = 3
o.showmode = false

o.clipboard = "unnamedplus"
o.cursorline = true
o.cursorlineopt = "both"

-- indenting
o.expandtab = true
o.shiftwidth = 2
o.smartindent = true
o.tabstop = 2
o.softtabstop = 2
o.colorcolumn = "120"

-- zR opens all folds, zM closes them, and za toggles the fold under the cursor.
o.foldmethod = "indent"
o.foldlevel = 99
o.foldlevelstart = 10
o.foldnestmax = 10

opt.fillchars = { eob = " " }
o.ignorecase = true
o.smartcase = true
o.mouse = "a"

-- Always show the signcolumn, otherwise it would shift the text each time
-- diagnostics appeared/became resolved
vim.opt.signcolumn = "yes"
vim.diagnostic.config {
    virtual_text = false, -- Hide inline diagnostics
    float = {
        wrap = true, -- Wrap text in floating windows
        max_width = 80, -- Limit the window width
        format = function(diagnostic)
            local details = {}
            if diagnostic.source and diagnostic.source ~= "" then
                table.insert(details, diagnostic.source)
            end
            if diagnostic.code and diagnostic.code ~= "" then
                table.insert(details, tostring(diagnostic.code))
            end
            if #details == 0 then
                return diagnostic.message
            end
            return diagnostic.message .. " (" .. table.concat(details, ": ") .. ")"
        end,
    },
}

-- numbers
o.number = true
o.numberwidth = 2
o.ruler = false

-- disable nvim intro
opt.shortmess:append "sI"

o.splitbelow = true
o.splitright = true
o.timeoutlen = 400
o.undofile = true

-- interval for writing swap file to disk, also used by gitsigns
o.updatetime = 250

-- go to previous/next line with h,l,left arrow and right arrow
-- when cursor reaches end/beginning of line
opt.whichwrap:append "<,>,[,],h,l"

-- disable some default providers
g.loaded_node_provider = 0
g.loaded_python3_provider = 0
g.loaded_perl_provider = 0
g.loaded_ruby_provider = 0

-- Make language servers and Go tools available before plugins initialize.
local is_windows = vim.fn.has "win32" ~= 0
local delim = is_windows and ";" or ":"
local paths = { vim.fs.joinpath(vim.fn.stdpath "data", "mason", "bin") }

if vim.env.GOBIN and vim.env.GOBIN ~= "" then
    table.insert(paths, vim.env.GOBIN)
else
    local gopath = vim.env.GOPATH
    if not gopath or gopath == "" then
        gopath = vim.fs.joinpath(vim.uv.os_homedir(), "go")
    end

    for _, path in ipairs(vim.split(gopath, delim, { trimempty = true })) do
        table.insert(paths, vim.fs.joinpath(path, "bin"))
    end
end

vim.env.PATH = table.concat(paths, delim) .. delim .. vim.env.PATH
