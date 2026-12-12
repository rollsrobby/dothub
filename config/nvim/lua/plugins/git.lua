local function create_worktree()
  -- The extension changes into the common Git directory before opening
  -- Telescope. Keep the branch picker and relative paths in the checkout.
  local cwd = vim.fn.getcwd()
  local root = vim.fn.systemlist({ 'git', 'rev-parse', '--show-toplevel' })[1]
  local prefix = vim.v.shell_error == 0 and (vim.fs.dirname(root) .. '/') or nil
  local ok, err = pcall(require('telescope').extensions.git_worktree.create_git_worktree, {
    cwd = cwd,
    prefix = prefix,
  })
  if vim.fn.getcwd() ~= cwd then vim.api.nvim_set_current_dir(cwd) end
  if not ok then error(err) end
end

local function find_worktree()
  require('telescope').extensions.git_worktree.git_worktree()
  -- Use the same directory handling for creation from inside the picker.
  if vim.bo.filetype == 'TelescopePrompt' then
    vim.keymap.set({ 'i', 'n' }, '<M-c>', function()
      require('telescope.actions').close(vim.api.nvim_get_current_buf())
      create_worktree()
    end, { buffer = true, desc = 'Create Git worktree' })
  end
end

return {
  {
    'polarmutex/git-worktree.nvim',
    version = '^2',
    dependencies = { 'nvim-lua/plenary.nvim', 'nvim-telescope/telescope.nvim' },
    keys = {
      {
        '<leader>fw',
        find_worktree,
        desc = 'Find worktree',
      },
      {
        '<leader>gw',
        create_worktree,
        desc = 'Create Git worktree',
      },
    },
    config = function()
      local Hooks = require('git-worktree.hooks');
      local config = require('git-worktree.config');
      local update_on_switch = Hooks.builtins.update_current_buffer_on_switch

      Hooks.register(Hooks.type.SWITCH, function(path, prev_path)
        vim.notify("Moved from " .. prev_path .. " to " .. path)
        update_on_switch(path, prev_path)
      end)

      Hooks.register(Hooks.type.DELETE, function()
        vim.cmd(config.update_on_change_command)
      end)
      require('telescope').load_extension('git_worktree')
    end
  },
  {
    'tpope/vim-fugitive',
  },
  {
    'lewis6991/gitsigns.nvim',
    config = function()
      require('gitsigns').setup({
        current_line_blame = true,
      })
    end
  }
}
