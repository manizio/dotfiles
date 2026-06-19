return {
    {
        'VonHeikemen/lsp-zero.nvim',
        branch = 'v3.x',
        lazy = true,
        config = false,
        init = function()
            -- Disable automatic setup, we are doing it manually
            vim.g.lsp_zero_extend_cmp = 0
            vim.g.lsp_zero_extend_lspconfig = 0
        end,
    },
    {
        'williamboman/mason.nvim',
        lazy = false,
        config = true,
    },

    -- Autocompletion
    {
        'hrsh7th/nvim-cmp',
        event = 'InsertEnter',
        dependencies = {
            { 'L3MON4D3/LuaSnip' },
        },
        config = function()
            -- Here is where you configure the autocompletion settings.
            local lsp_zero = require('lsp-zero')
            lsp_zero.extend_cmp()

            -- And you can configure cmp even more, if you want to.
            local cmp = require('cmp')
            local cmp_action = lsp_zero.cmp_action()

            cmp.setup({
                formatting = lsp_zero.cmp_format({ details = true }),
                mapping = cmp.mapping.preset.insert({
                    ['<C-Space>'] = cmp.mapping.complete(),
                    ['<C-y>'] = cmp.mapping.confirm({ select = false }),
                    ['<C-u>'] = cmp.mapping.scroll_docs(-4),
                    ['<C-d>'] = cmp.mapping.scroll_docs(4),
                    ['<C-f>'] = cmp_action.luasnip_jump_forward(),
                    ['<C-b>'] = cmp_action.luasnip_jump_backward(),
                }),
                snippet = {
                    expand = function(args)
                        require('luasnip').lsp_expand(args.body)
                    end,
                },
            })
        end
    },

    -- LSP
    {
        'neovim/nvim-lspconfig',
        cmd = { 'LspInfo', 'LspInstall', 'LspStart' },
        event = { 'BufReadPre', 'BufNewFile' },
        dependencies = {
            { 'hrsh7th/cmp-nvim-lsp' },
            { 'williamboman/mason-lspconfig.nvim' },
        },
        opts = {
            servers = {
                copilot = { enabled = false},
            }
        },
        config = function()
            -- This is where all the LSP shenanigans will live
            local lsp_zero = require('lsp-zero')
            lsp_zero.extend_lspconfig()

            --- if you want to know more about lsp-zero and mason.nvim
            --- read this: https://github.com/VonHeikemen/lsp-zero.nvim/blob/v3.x/doc/md/guides/integrate-with-mason-nvim.md
            lsp_zero.on_attach(function(client, bufnr)
                -- see :help lsp-zero-keybindings
                -- to learn the available actions
                local opts = { buffer = bufnr, remap = false }
                local keymap = vim.keymap

                keymap.set("n", "gd", function() vim.lsp.buf.definition() end, opts)
                keymap.set("n", "K", function() vim.lsp.buf.hover() end, opts)
                keymap.set("n", "<leader>vws", function() vim.lsp.buf.workspace_symbol() end, opts)
                keymap.set("n", "<leader>vd", function() vim.diagnostic.open_float() end, opts)
                keymap.set("n", "[d", function() vim.diagnostic.goto_next() end, opts)
                keymap.set("n", "]d", function() vim.diagnostic.goto_prev() end, opts)
                keymap.set("n", "<leader>vca", function() vim.lsp.buf.code_action() end, opts)
                keymap.set("n", "<leader>vrr", function() vim.lsp.buf.references() end, opts)
                keymap.set("n", "<leader>vrn", function() vim.lsp.buf.rename() end, opts)
                keymap.set("i", "<C-h>", function() vim.lsp.buf.signature_help() end, opts)
            end)

            local vue_language_server_path = vim.fn.stdpath('data') ..
            "/mason/packages/vue-language-server/node_modules/@vue/language-server"
            local vue_plugin = {
                name = '@vue/typescript-plugin',
                location = vue_language_server_path,
                languages = { 'vue' },
                configNamespace = 'typescript',
            }

            require('mason-lspconfig').setup({
                ensure_installed = {
                    'ts_ls',
                    'eslint',
                    'lua_ls',
                    'rust_analyzer',
                    'pyright',
                    'biome',
                    'gopls',
                    'vue_ls'
                },
                handlers = {
                    -- this first function is the "default handler"
                    -- it applies to every language server without a "custom handler"
                    function(server_name)
                        require('lspconfig')[server_name].setup({})
                    end,

                    -- this is the "custom handler" for `lua_ls`
                    lua_ls = function()
                        -- (Optional) Configure lua language server for neovim
                        local lua_opts = lsp_zero.nvim_lua_ls()
                        require('lspconfig').lua_ls.setup(lua_opts)
                    end,
                    vue_ls = function()
                        require('lspconfig').vue_ls.setup({
                            on_init = function(client)
                                client.handlers['tsserver/request'] = function(_, result, context)
                                    local ts_clients = vim.lsp.get_clients({ bufnr = context.bufnr, name = 'ts_ls' })
                                    local vtsls_clients = vim.lsp.get_clients({ bufnr = context.bufnr, name = 'vtsls' })
                                    local clients = {}

                                    vim.list_extend(clients, ts_clients)
                                    vim.list_extend(clients, vtsls_clients)

                                    if #clients == 0 then
                                        vim.notify(
                                        'Could not find `vtsls` or `ts_ls` lsp client, `vue_ls` would not work without it.',
                                            vim.log.levels.ERROR)
                                        return
                                    end
                                    local ts_client = clients[1]

                                    local param = unpack(result)
                                    local id, command, payload = unpack(param)
                                    ts_client:exec_cmd({
                                        title = 'vue_request_forward', -- You can give title anything as it's used to represent a command in the UI, `:h Client:exec_cmd`
                                        command = 'typescript.tsserverRequest',
                                        arguments = {
                                            command,
                                            payload,
                                        },
                                    }, { bufnr = context.bufnr }, function(_, r)
                                        local response = r and r.body
                                        -- TODO: handle error or response nil here, e.g. logging
                                        -- NOTE: Do NOT return if there's an error or no response, just return nil back to the vue_ls to prevent memory leak
                                        local response_data = { { id, response } }

                                        ---@diagnostic disable-next-line: param-type-mismatch
                                        client:notify('tsserver/response', response_data)
                                    end)
                                end
                            end
                        })
                    end,

                    ts_ls = function()
                        require('lspconfig').ts_ls.setup({
                            filetypes = { 'typescript', 'javascript', 'javascriptreact', 'typescriptreact', 'vue' },
                            init_options = {
                                plugins = {
                                    vue_plugin,
                                },
                            },
                        })
                    end,
                }
            })
        end
    },
    -- Elixir tools
    {
        "elixir-tools/elixir-tools.nvim",
        version = "*",
        event = { "BufReadPre", "BufNewFile" },
        config = function()
            local elixir = require("elixir")
            local elixirls = require("elixir.elixirls")

            elixir.setup {
                nextls = { enable = true },
                elixirls = {
                    enable = true,
                    settings = elixirls.settings {
                        dialyzerEnabled = false,
                        enableTestLenses = false,
                    },
                    on_attach = function(client, bufnr)
                        vim.keymap.set("n", "<space>fp", ":ElixirFromPipe<cr>", { buffer = true, noremap = true })
                        vim.keymap.set("n", "<space>tp", ":ElixirToPipe<cr>", { buffer = true, noremap = true })
                        vim.keymap.set("v", "<space>em", ":ElixirExpandMacro<cr>", { buffer = true, noremap = true })
                    end,
                },
                projectionist = {
                    enable = true
                }
            }
        end,
        dependencies = {
            "nvim-lua/plenary.nvim",
        },
    }
}
