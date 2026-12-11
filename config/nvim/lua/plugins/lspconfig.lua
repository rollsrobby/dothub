return {
  "neovim/nvim-lspconfig",
  config = function()
    local capabilities = {
      general = {
        positionEncodings = { 'utf-16' }
      }
    }
    capabilities = require('blink.cmp').get_lsp_capabilities(capabilities);

    local on_attach = function(_, bufnr)
      local function map(key, action, desc)
        vim.keymap.set('n', key, action, { silent = true, buffer = bufnr, desc = desc })
      end
      map('grd', function() Snacks.picker.lsp_definitions() end, 'Go to definition')
      map('grr', function() Snacks.picker.lsp_references() end, 'Find references')
      map('gri', function() Snacks.picker.lsp_implementations() end, 'Find implementations')
      map('<leader>D', function() Snacks.picker.diagnostics_buffer() end, 'Buffer diagnostics')
      map('gra', vim.lsp.buf.code_action, 'Code actions')
    end

    vim.lsp.config('*', {
      root_markers = { '.git', '.bare' },
      on_attach = on_attach,
      capabilities = capabilities
    })

    -- Project-specific settings (e.g. experimental.configFile for a monorepo's
    -- CSS entry point) belong in that project's .nvim.lua, which exrc loads.
    -- Neovim merges them over this global config.
    vim.lsp.config('tailwindcss', {
      root_dir = function(bufnr, on_dir)
        -- Prefer the nearest directory holding a Tailwind config, so per-package
        -- configs in monorepos work. Otherwise fall back to the workspace or repo root.
        local root = vim.fs.root(bufnr, {
          'tailwind.config.js', 'tailwind.config.cjs', 'tailwind.config.mjs', 'tailwind.config.ts',
        }) or vim.fs.root(bufnr, { 'pnpm-workspace.yaml', '.git', '.bare' })
        if root then
          on_dir(root)
        end
      end,
      settings = {
        tailwindCSS = {
          classAttributes = {
            'class',
            'className',
            'class:list',
            'classList',
            'ngClass',
            'containerClassName',
            '.*ClassName',
          },
        },
      },
    })

    local log_dir = vim.fs.joinpath(vim.fn.stdpath("state"), "roslyn_ls", "logs")
    vim.fn.mkdir(log_dir, "p")
    vim.lsp.config('roslyn_ls', {
      root_dir = function(bufnr, on_dir)
        local root = vim.fs.root(bufnr, function(name)
          return name:match('%.slnx?$') ~= nil
        end) or vim.fs.root(bufnr, function(name)
          return name:match('%.csproj$') ~= nil
        end)
        if root then on_dir(root) end -- no root => server doesn't start for this buffer
      end,
      cmd = {
        'Microsoft.CodeAnalysis.LanguageServer',
        '--logLevel', 'Information',
        '--extensionLogDirectory', log_dir,
        '--stdio',
        '--autoLoadProjects',
      },
      on_attach = on_attach,
      capabilities = capabilities
    })

    vim.lsp.config('bicep', {
      cmd = { 'Bicep.LangServer' }
    })

    vim.lsp.enable({
      'bicep',
      'biome',
      'tsc',
      'jsonls',
      'tailwindcss',
      'docker_language_server',
      'yamlls',
      'lua_ls',
      'nixd',
      'roslyn_ls',
      'tombi'
    })
  end
}
