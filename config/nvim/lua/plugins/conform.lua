return {
  {
    'stevearc/conform.nvim',
    event = "BufWritePre",
    cmd = "ConformInfo",
    opts = {
      formatters_by_ft = {
        lua = { "stylua" },
        nix = { "nixfmt" },
        javascript = { "biome-check" },
        javascriptreact = { "biome-check" },
        typescript = { "biome-check" },
        typescriptreact = { "biome-check" },
        css = { "biome" },
        json = { "biome", "jq", stop_after_first = true },
        jsonc = { "biome" },
        html = { "biome" },
        toml = { "tombi" }
      },
      format_on_save = function(buf)
        if vim.g.disable_autoformat or vim.b[buf].disable_autoformat then return end
        return { timeout_ms = 500, lsp_format = "fallback" }
      end,
    },
    keys = {
      {
        "<leader>uf",
        function()
          vim.b.disable_autoformat = not vim.b.disable_autoformat
          vim.notify("Buffer format on save: " .. (vim.b.disable_autoformat and "off" or "on"))
        end,
        desc = "Toggle buffer format on save",
      },
      {
        "<leader>uF",
        function()
          vim.g.disable_autoformat = not vim.g.disable_autoformat
          vim.notify("Global format on save: " .. (vim.g.disable_autoformat and "off" or "on"))
        end,
        desc = "Toggle global format on save",
      },
      {
        "<leader>gf",
        function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end,
        mode = "",
        desc = "[F]ormat buffer",
      },
    },
  }
}
