return {
  {
    "folke/tokyonight.nvim",
    config = function()
      require("tokyonight").setup({
        on_highlights = function(hl, colors)
          -- Leave the foreground to syntax and semantic highlighting.
          hl.LspReferenceText = { bg = colors.bg_visual }
          hl.LspReferenceRead = { link = "LspReferenceText" }
          hl.LspReferenceTarget = { link = "LspReferenceText" }
          hl.LspReferenceWrite = { bg = colors.bg_visual, underline = true, sp = colors.blue }
        end,
      })
      vim.cmd.colorscheme "tokyonight-night"
    end
  },
  {
    "brenoprata10/nvim-highlight-colors",
    config = function()
      require("nvim-highlight-colors").setup({});
    end
  },
}
