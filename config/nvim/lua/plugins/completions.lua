return {
  {
    'saghen/blink.cmp',
    -- dependencies = 'rafamadriz/friendly-snippets',
    version = 'v1.*',

    ---@module 'blink.cmp'
    ---@type blink.cmp.Config
    opts = {
      keymap = { preset = 'default' },

      appearance = {
        use_nvim_cmp_as_default = true,
        nerd_font_variant = 'mono'
      },
      completion = {
        keyword = {
          range = 'full'
        },
        accept = {
          auto_brackets = {
            enabled = false
          },
        },
        documentation = {
          auto_show = true,
          auto_show_delay_ms = 500,
        },
        menu = {
          draw = {
            columns = {
              { "kind_icon", "label", "label_description", gap = 1 },
              { "kind" }
            },
            treesitter = { 'lsp' },
            components = {
              kind_icon = {
                text = function(ctx)
                  -- default kind icon
                  local icon = ctx.kind_icon
                  -- if LSP source, check for color derived from documentation
                  if ctx.item.source_name == "LSP" then
                    local color_item = require("nvim-highlight-colors").format(ctx.item.documentation,
                      { kind = ctx.kind })
                    if color_item and color_item.abbr ~= "" then
                      icon = color_item.abbr
                    end
                  end
                  return icon .. ctx.icon_gap
                end,
                highlight = function(ctx)
                  -- default highlight group
                  local highlight = "BlinkCmpKind" .. ctx.kind
                  -- if LSP source, check for color derived from documentation
                  if ctx.item.source_name == "LSP" then
                    local color_item = require("nvim-highlight-colors").format(ctx.item.documentation,
                      { kind = ctx.kind })
                    if color_item and color_item.abbr_hl_group then
                      highlight = color_item.abbr_hl_group
                    end
                  end
                  return highlight
                end,
              },
            },
          }
        },
      },

      sources = {
        default = { 'lsp', 'path', 'buffer' },
        per_filetype = { sql = { 'dadbod' } },
        providers = {
          dadbod = { name = 'Dadbod', module = 'vim_dadbod_completion.blink' },
          lsp = {
            -- tsc returns edits covering the whole string literal, possibly across lines.
            -- End them at the cursor; blink then shifts the end by the typed characters.
            transform_items = function(ctx, items)
              local row, byte_col = unpack(vim.api.nvim_win_get_cursor(0))
              local line = vim.api.nvim_get_current_line()
              local before, after = line:sub(1, byte_col), line:sub(byte_col + 1)
              local quote = before:match('.*(["\'])')
              local unclosed = quote ~= nil and select(2, before:gsub(quote, '')) % 2 == 1
                  and not after:find(quote, 1, true)
              for _, item in ipairs(items) do
                local edit = item.textEdit
                local range = edit and (edit.range or edit.replace)
                if range and item.cursor_column and range.start.line <= row - 1
                    and (range['end'].line > row - 1 or (range['end'].line == row - 1 and range['end'].character > item.cursor_column)) then
                  range['end'] = { line = row - 1, character = item.cursor_column }
                  if unclosed then
                    edit.newText = edit.newText .. quote
                  end
                end
              end
              return items
            end,
          },
        }
      },

      fuzzy = { implementation = "prefer_rust_with_warning" },

      signature = { enabled = true },
    },
  },
}
