return {
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    event = { "BufReadPre", "BufNewFile" },
    build = ":TSUpdate",
    dependencies = {
        "windwp/nvim-ts-autotag",
    },
    config = function()
        local treesitter = require("nvim-treesitter")
        local autotag = require("nvim-ts-autotag")

        local ensure_installed = {
            "c",
            "lua",
            "javascript",
            "typescript",
            "vim",
            "vimdoc",
            "query",
            "html",
            "elixir",
            "heex",
            "eex",
            "markdown",
            "markdown_inline"
        }

        treesitter.install(ensure_installed)
        autotag.setup({
            opts = {
                enable_close = true,
                enable_rename = true,
            }
        })

        -- Create an augroup to prevent duplicate autocommands if config reloads
        local ts_group = vim.api.nvim_create_augroup("NativeTreesitterHighlight", { clear = true })

        vim.api.nvim_create_autocmd("FileType", {
          group = ts_group,
          desc = "Automatically start native tree-sitter highlighting when a parser is available",
          callback = function(args)
            -- Check if Neovim recognizes a parser mapped to this filetype
            local lang = vim.treesitter.language.get_lang(vim.bo[args.buf].filetype)
            
            -- Attempt to start treesitter safely; if it fails/lacks parser, fallback to regular syntax
            if lang and pcall(vim.treesitter.start, args.buf, lang) then
              -- Optional: Also enable native treesitter code folding
            else
              vim.cmd("syntax on")
            end
          end,
        })

    end,
}
