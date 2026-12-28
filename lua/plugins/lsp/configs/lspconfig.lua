require "coq"

local map = vim.keymap.set

local function on_attach(args)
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

-- gopls rejects semantic token requests over 100,000 bytes (internal/golang/semtok.go).
local go_tokens = vim.api.nvim_create_augroup("user_go_tokens", { clear = true })

local function watch_go_size(_, buf)
    local scope = { group = go_tokens, buffer = buf }
    if #vim.api.nvim_get_autocmds(scope) > 0 then
        return -- Another gopls client already watches this buffer.
    end

    local tokens = vim.lsp.semantic_tokens
    local filter = { bufnr = buf }

    local function resume()
        if vim.b[buf].go_tokens_paused then
            tokens.enable(tokens.is_enabled(), filter)
            vim.b[buf].go_tokens_paused = nil
        end
    end

    local function update()
        if vim.bo[buf].filetype ~= "go" or lsp_bytes(buf) <= 100000 then
            resume()
        elseif tokens.is_enabled(filter) then
            tokens.enable(false, filter)
            vim.b[buf].go_tokens_paused = true
        end
    end

    update()

    vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "TextChangedP", "BufReadPost", "FileType" }, {
        group = go_tokens,
        buffer = buf,
        callback = update,
    })

    -- LspDetach fires before the client leaves. Remove the handlers immediately,
    -- but resume tokens afterwards to avoid sending a final request to gopls.
    vim.api.nvim_create_autocmd("LspDetach", {
        group = go_tokens,
        buffer = buf,
        callback = function(args)
            for _, client in ipairs(vim.lsp.get_clients { name = "gopls", bufnr = buf }) do
                if client.id ~= args.data.client_id then
                    return
                end
            end

            vim.api.nvim_clear_autocmds(scope)

            vim.schedule(function()
                if vim.api.nvim_buf_is_valid(buf) and #vim.api.nvim_get_autocmds(scope) == 0 then
                    resume()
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
