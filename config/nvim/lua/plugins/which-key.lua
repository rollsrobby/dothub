return {
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      spec = {
        { "<leader>9", group = "AI", mode = { "n", "x" } },
        { "<leader>b", group = "Buffers" },
        { "<leader>d", group = "Debugging / Database" },
        { "<leader>f", group = "Find" },
        { "<leader>g", group = "Git" },
        { "<leader>l", group = "Logging", mode = { "n", "x" } },
        { "<leader>r", group = "Refactoring", mode = { "n", "x" } },
        { "<leader>u", group = "Toggles" },
        { "<leader>x", group = "Diagnostics / Execution", mode = { "n", "x" } },
      },
    },
    keys = {
      {
        "<leader>?",
        function()
          require("which-key").show({ global = false })
        end,
        desc = "Buffer Local Keymaps (which-key)",
      },
    },
  } }
