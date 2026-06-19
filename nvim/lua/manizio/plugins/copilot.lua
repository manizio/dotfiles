return {
  "zbirenbaum/copilot.lua",
  cmd = "Copilot",
  build = ":Copilot auth",
  event = "InsertEnter", -- Better for performance than BufReadPost
  opts = {
    suggestion = {
      enabled = true,
      auto_trigger = true,
      keymap = {
        accept = "<C-y>", -- Press Alt + L to accept a suggestion
        next = "<C-n>",  -- Press Alt + ] for next suggestion
        prev = "<C-p>",  -- Press Alt + [ for previous suggestion
        dismiss = "<C-h>", -- Press Ctrl + ] to hide suggestion
      },
    },
    panel = { enabled = false },
    filetypes = {
      markdown = true,
      help = true,
    },
  },
}

