vim.opt.exrc = true
vim.opt.relativenumber = true
vim.opt.number = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.undofile = true
vim.opt.updatetime = 250
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.shiftwidth = 2
vim.opt.signcolumn = "yes:1"
vim.opt.scrolloff = 10
vim.opt.scrolloffpad = 1
vim.opt.expandtab = true
vim.opt.clipboard = "unnamedplus"
vim.opt.cursorline = true
vim.opt.winborder = "rounded"
vim.opt.foldenable = false
vim.opt.cmdheight = 0

-- local progress = vim.ui.progress_status()
require('vim._core.ui2').enable()

vim.cmd('packadd nvim.undotree')

vim.keymap.set("n", "<space>xf", "<cmd>source %<CR>", { desc = "Execute Lua file" })
vim.keymap.set("n", "<space>xl", "<cmd>.lua<CR>", { desc = "Execute Lua line" })
vim.keymap.set("x", "<space>xl", ":lua<CR>", { desc = "Execute selected Lua lines" })

-- vim.keymap.set("n", "<C-h>", "<C-w>h", { desc = "Window navigation left", noremap = true, silent = true })
-- vim.keymap.set("n", "<C-j>", "<C-w>j", { desc = "Window navigation down", noremap = true, silent = true })
-- vim.keymap.set("n", "<C-k>", "<C-w>k", { desc = "Window navigation up", noremap = true, silent = true })
-- vim.keymap.set("n", "<C-l>", "<C-w>l", { desc = "Window navigation right", noremap = true, silent = true })

vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move selection down", noremap = true, silent = true })
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move selection up", noremap = true, silent = true })

vim.keymap.set("n", "J", "mzJ`z", { desc = "Keep cursor in place when joining lines", noremap = true, silent = true })
vim.keymap.set("v", ">", ">gv", { desc = "Stay in visual when indenting right", noremap = true, silent = true })
vim.keymap.set("v", "<", "<gv", { desc = "Stay in visual when indenting left", noremap = true, silent = true })
vim.keymap.set("n", "<C-u>", "<C-u>zz", { desc = "Stay centered when moving up", noremap = true, silent = true })
vim.keymap.set("n", "<C-d>", "<C-d>zz", { desc = "Stay centered when moving down", noremap = true, silent = true })

vim.keymap.set("v", "p", '"_dP', { desc = "Do not yank on paste", noremap = true, silent = true })
vim.keymap.set("n", "x", '"_x', { desc = "Do not yank on delete", silent = true })

vim.keymap.set("n", "<esc>", "<cmd>nohlsearch<cr>", { desc = "Remove search highlight", noremap = false, silent = true })

-- vim.keymap.set("i", "jj", "<Esc>");
-- vim.keymap.set("i", "jk", "<Esc>");
-- vim.bo.formatexpr = "v:vim.lsp.formatexpr()"

vim.api.nvim_create_autocmd({ 'TextYankPost', 'TextPutPost' }, {
  desc = 'Highlight yanked and pasted text',
  group = vim.api.nvim_create_augroup('highlight-text', { clear = true }),
  callback = function()
    vim.hl.hl_op({ timeout = 150 })
  end
})

vim.api.nvim_create_autocmd('FileType', {
  desc = 'Log the current word or selected expression',
  pattern = { 'javascript', 'typescript', 'javascriptreact', 'typescriptreact', 'cs' },
  group = vim.api.nvim_create_augroup('log-expression', { clear = true }),
  callback = function(args)
    require('config.log').setup(args.buf, args.match)
  end
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = "json",
  callback = function()
    vim.bo.formatprg = "jq ."
  end,
})

local available_parsers
vim.api.nvim_create_autocmd("FileType", {
  callback = function(args)
    local ft = vim.bo[args.buf].filetype
    if ft == "bigfile" then return end
    local lang = vim.treesitter.language.get_lang(ft)
    if not lang then return end
    if vim.treesitter.language.add(lang) then
      vim.treesitter.start(args.buf, lang)
      return
    end

    local ts = require("nvim-treesitter")
    available_parsers = available_parsers or ts.get_available()
    if vim.tbl_contains(available_parsers, lang) then
      ts.install(lang):await(vim.schedule_wrap(function(err)
        if not err and vim.api.nvim_buf_is_loaded(args.buf) and vim.bo[args.buf].filetype == ft
            and vim.treesitter.language.add(lang) then
          vim.treesitter.start(args.buf, lang)
        end
      end))
    end
  end,
})

local signs = { Error = ' ', Warn = ' ', Hint = '󰠠 ', Info = ' ' }
vim.diagnostic.config({
  severity_sort = true,
  virtual_text = { current_line = true, spacing = 2, prefix = "●" },
  float = { border = "rounded", source = "if_many" },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = signs.Error,
      [vim.diagnostic.severity.WARN] = signs.Warn,
      [vim.diagnostic.severity.HINT] = signs.Hint,
      [vim.diagnostic.severity.INFO] = signs.Info,
    }
  }
})
