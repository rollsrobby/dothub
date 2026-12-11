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
  {
    "sainnhe/gruvbox-material",
    enabled = true,
    priority = 1000,
    config = function()
      -- vim.g.gruvbox_material_transparent_background = 1
      vim.g.gruvbox_material_foreground = "mix"
      vim.g.gruvbox_material_background = "hard"
      vim.g.gruvbox_material_ui_contrast = "high"
      vim.g.gruvbox_material_float_style = "bright"
      vim.g.gruvbox_material_statusline_style = "material"
      vim.g.gruvbox_material_cursor = "auto"

      -- vim.g.gruvbox_material_colors_override = { bg0 = '#16181A' } -- #0e1010
      vim.g.gruvbox_material_better_performance = 1

      -- vim.cmd.colorscheme("gruvbox-material")
    end,
  },
}
