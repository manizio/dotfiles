return {
    {
        'mason-org/mason.nvim',
        lazy = false,
        opts = {},
    },

    -- Autocompletion
    {
        'hrsh7th/nvim-cmp',
        event = 'InsertEnter',
        dependencies = {
            { 'L3MON4D3/LuaSnip' },
            { 'hrsh7th/cmp-nvim-lsp' },
        },
        config = function()
            local cmp = require('cmp')
            local luasnip = require('luasnip')

            cmp.setup({
                snippet = {
                    expand = function(args)
                        luasnip.lsp_expand(args.body)
                    end,
                },
                mapping = cmp.mapping.preset.insert({
                    ['<C-Space>'] = cmp.mapping.complete(),
                    ['<C-y>'] = cmp.mapping.confirm({ select = false }),
                    ['<C-u>'] = cmp.mapping.scroll_docs(-4),
                    ['<C-d>'] = cmp.mapping.scroll_docs(4),
                    ['<C-f>'] = cmp.mapping(function(fallback)
                        if luasnip.jumpable(1) then
                            luasnip.jump(1)
                        else
                            fallback()
                        end
                    end, { 'i', 's' }),
                    ['<C-b>'] = cmp.mapping(function(fallback)
                        if luasnip.jumpable(-1) then
                            luasnip.jump(-1)
                        else
                            fallback()
                        end
                    end, { 'i', 's' }),
                }),
                sources = cmp.config.sources({
                    { name = 'nvim_lsp' },
                    { name = 'luasnip' },
                }),
            })
        end,
    },

    -- LSP (API Nativa Neovim 0.11+)
    {
        'neovim/nvim-lspconfig',
        cmd = { 'LspInstall', 'LspUninstall' },
        event = { 'BufReadPre', 'BufNewFile' },
        dependencies = {
            { 'hrsh7th/cmp-nvim-lsp' },
            { 'mason-org/mason-lspconfig.nvim' },
        },
        config = function()
            -- Capacidades do nvim-cmp aplicadas globalmente a todos os LSPs
            vim.lsp.config('*', {
                capabilities = require('cmp_nvim_lsp').default_capabilities(),
            })

            -- Atalhos de teclado ao anexar qualquer servidor LSP (incluindo Elixir)
            vim.api.nvim_create_autocmd('LspAttach', {
                group = vim.api.nvim_create_augroup('UserLspConfig', { clear = true }),
                callback = function(ev)
                    local opts = { buffer = ev.buf, remap = false }
                    local keymap = vim.keymap

                    keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
                    keymap.set('n', 'K', vim.lsp.buf.hover, opts)
                    keymap.set('n', '<leader>vws', vim.lsp.buf.workspace_symbol, opts)
                    keymap.set('n', '<leader>vd', vim.diagnostic.open_float, opts)
                    keymap.set('n', '[d', function() vim.diagnostic.jump({ count = 1, float = true }) end, opts)
                    keymap.set('n', ']d', function() vim.diagnostic.jump({ count = -1, float = true }) end, opts)
                    keymap.set('n', '<leader>vca', vim.lsp.buf.code_action, opts)
                    keymap.set('n', '<leader>vrr', vim.lsp.buf.references, opts)
                    keymap.set('n', '<leader>vrn', vim.lsp.buf.rename, opts)
                    keymap.set('i', '<C-h>', vim.lsp.buf.signature_help, opts)
                end,
            })

            -- Configuração do lua_ls para reconhecer o vim global
            vim.lsp.config('lua_ls', {
                settings = {
                    Lua = {
                        runtime = { version = 'LuaJIT' },
                        diagnostics = { globals = { 'vim' } },
                        workspace = {
                            checkThirdParty = false,
                            library = { vim.env.VIMRUNTIME },
                        },
                    },
                },
            })

            -- Configuração do TypeScript + Plugin do Vue
            local vue_language_server_path = vim.fn.stdpath('data')
                .. '/mason/packages/vue-language-server/node_modules/@vue/language-server'

            vim.lsp.config('ts_ls', {
                filetypes = { 'typescript', 'javascript', 'javascriptreact', 'typescriptreact', 'vue' },
                init_options = {
                    plugins = {
                        {
                            name = '@vue/typescript-plugin',
                            location = vue_language_server_path,
                            languages = { 'vue' },
                            configNamespace = 'typescript',
                        },
                    },
                },
            })

            -- Instalação e ativação automática dos servidores via Mason-LSPConfig v2
            require('mason-lspconfig').setup({
                ensure_installed = {
                    'ts_ls',
                    'eslint',
                    'lua_ls',
                    'rust_analyzer',
                    'pyright',
                    'biome',
                    'gopls',
                    'vue_ls',
                    'expert',
                },
            })
        end,
    },

    -- Elixir tools (mantido intacto)
    {
        'elixir-tools/elixir-tools.nvim',
        version = '*',
        event = { 'BufReadPre', 'BufNewFile' },
        config = function()
            local elixir = require('elixir')
            local elixirls = require('elixir.elixirls')

            elixir.setup({
                nextls = { enable = false },
                elixirls = { enable = false },
                projectionist = {
                    enable = true,
                },
            })
        end,
        dependencies = {
            'nvim-lua/plenary.nvim',
        },
    },
}

