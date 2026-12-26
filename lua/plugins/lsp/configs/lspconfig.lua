require "coq"

local map = vim.keymap.set

local on_attach = function(args)
    local bufnr = args.buf

    local function opts(desc)
        return { buffer = bufnr, desc = "LSP " .. desc }
    end

    map("n", "gD", vim.lsp.buf.declaration, opts "Go to declaration")
    map("n", "<leader>sh", vim.lsp.buf.signature_help, opts "Show signature help")
    map("n", "<leader>wa", vim.lsp.buf.add_workspace_folder, opts "Add workspace folder")
    map("n", "<leader>wr", vim.lsp.buf.remove_workspace_folder, opts "Remove workspace folder")

    map("n", "<leader>D", vim.lsp.buf.type_definition, opts "Go to type definition")
    map("n", "<leader>ra", vim.lsp.buf.rename, opts "Rename")

    map({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, opts "Code action")
    map("n", "gd", "<cmd>Telescope lsp_definitions<CR>", opts "Go to definition")
    map("n", "gr", "<cmd>Telescope lsp_references<CR>", opts "Show references")
    map("n", "gi", "<cmd>Telescope lsp_implementations<CR>", opts "Go to implementation")
end

vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("user_lsp_mappings", { clear = true }),
    callback = on_attach,
})

vim.lsp.inlay_hint.enable(true)

-- lua_ls configuration with vim.lsp.config
vim.lsp.config("lua_ls", {
    settings = {
        Lua = {
            diagnostics = {
                globals = { "vim" },
            },
            workspace = {
                library = {
                    vim.fn.expand "$VIMRUNTIME/lua",
                    vim.fn.expand "$VIMRUNTIME/lua/vim/lsp",
                    vim.fn.stdpath "data" .. "/lazy/lazy.nvim/lua/lazy",
                    "${3rd}/luv/library",
                },
                maxPreload = 100000,
                preloadFileSize = 10000,
            },
        },
    },
})

-- gopls rejects semantic token requests larger than 100,000 bytes (internal/golang/semtok.go).
-- Limit only the affected buffer, including when an edit crosses the threshold.
local go_tokens = vim.api.nvim_create_augroup("user_go_tokens", { clear = true })
local function lsp_bytes(buf)
    local lines = vim.api.nvim_buf_line_count(buf)
    local bytes = vim.api.nvim_buf_get_offset(buf, lines)
    local options = vim.bo[buf]
    -- 'fixendofline' counts a future on-disk newline that LSP does not send.
    if not options.eol and options.fixendofline and not options.binary then
        bytes = bytes - 1
    end
    -- Buffer offsets count every line break as one byte. LSP preserves CRLF.
    if options.fileformat == "dos" then
        bytes = bytes + lines - (options.eol and 0 or 1)
    end
    return bytes
end

local function pause_go_tokens(buf, pause)
    if pause == (vim.b[buf].go_tokens_paused == true) then
        return
    end
    local filter = { bufnr = buf }
    if pause and not vim.lsp.semantic_tokens.is_enabled(filter) then
        return
    end
    vim.lsp.semantic_tokens.enable(not pause, filter)
    vim.b[buf].go_tokens_paused = pause
end

local function watch_go_size(client, buf)
    local function update()
        pause_go_tokens(buf, vim.bo[buf].filetype == "go" and lsp_bytes(buf) > 100000)
    end
    vim.api.nvim_clear_autocmds { group = go_tokens, buffer = buf }
    update()
    vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "TextChangedP", "BufReadPost", "FileType" }, {
        group = go_tokens,
        buffer = buf,
        callback = update,
    })
    vim.api.nvim_create_autocmd("LspDetach", {
        group = go_tokens,
        buffer = buf,
        callback = function(args)
            if args.data.client_id ~= client.id then
                return
            end
            vim.api.nvim_clear_autocmds { group = go_tokens, buffer = buf }
            -- LspDetach runs before gopls is removed. Re-enabling now would send one last request.
            vim.schedule(function()
                if vim.api.nvim_buf_is_valid(buf) and #vim.lsp.get_clients { name = "gopls", bufnr = buf } == 0 then
                    pause_go_tokens(buf, false)
                end
            end)
        end,
    })
end

vim.lsp.config("gopls", {
    on_attach = watch_go_size,
    settings = {
        gopls = {
            matcher = "CaseInsensitive",
            semanticTokens = true,
            completeUnimported = true,
            usePlaceholders = true,
            analyses = {
                unusedparams = true,
                shadow = true,
                nilness = true,
                unusedwrite = true,
            },
            staticcheck = true,
            gofumpt = false,
            hints = {
                assignVariableTypes = true,
                compositeLiteralFields = true,
                constantValues = true,
                functionTypeParameters = true,
                parameterNames = true,
                rangeVariableTypes = true,
            },
        },
    },
})

-- kotlin_lsp configuration (with explicit cmd for brew path)
vim.lsp.config("kotlin_lsp", {
    cmd = { "kotlin-lsp", "--stdio" },
})

vim.lsp.config("clangd", {
    cmd = { "clangd", "--log=error" },
    before_init = function(params)
        -- clangd negotiates position encodings through the standard LSP capability.
        params.capabilities.offsetEncoding = nil
    end,
})

local servers = {
    gopls = "gopls",
    lua_ls = "lua-language-server",
    kotlin_lsp = "kotlin-lsp",
    html = "vscode-html-language-server",
    cssls = "vscode-css-language-server",
    yamlls = "yaml-language-server",
    ts_ls = "typescript-language-server",
    pyright = "pyright-langserver",
    clangd = "clangd",
    tailwindcss = "tailwindcss-language-server",
    buf_ls = "buf",
    jdtls = "jdtls",
    nginx_language_server = "nginx-language-server",
}

for server, command in pairs(servers) do
    if vim.fn.executable(command) == 1 then
        vim.lsp.enable(server)
    end
end
