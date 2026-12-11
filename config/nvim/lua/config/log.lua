local M = {}

local function log(call)
  local mode = vim.fn.mode()
  local row = vim.fn.line('.')
  local expression
  if mode == 'n' then
    expression = vim.fn.expand('<cword>')
  else
    -- Read the selection directly so neither registers nor the clipboard change.
    local anchor, cursor = vim.fn.getpos('v'), vim.fn.getpos('.')
    local lines = vim.fn.getregion(anchor, cursor, {
      type = mode,
      exclusive = vim.o.selection == 'exclusive',
    })
    row = math.max(anchor[2], cursor[2])
    expression = vim.trim(table.concat(lines, '\n'))
    vim.cmd.normal({ args = { '\27' }, bang = true })
  end
  if expression == '' then return end

  local label = expression:gsub('\\', '\\\\'):gsub('\n', '\\n')
  local statement
  if call == 'Console.WriteLine' then
    label = label:gsub('"', '\\"'):gsub('{', '{{'):gsub('}', '}}')
    statement = ('Console.WriteLine($"%s: {(%s)}");'):format(label, expression)
  else
    label = label:gsub("'", "\\'")
    statement = ("%s('%s:', %s);"):format(call, label, expression)
  end

  local indent = vim.fn.getline(row):match('^%s*')
  vim.api.nvim_buf_set_lines(0, row, row, false, vim.split(indent .. statement, '\n'))
  vim.api.nvim_win_set_cursor(0, { row + 1, #indent })
end

function M.setup(buf, ft)
  local function map(key, call)
    vim.keymap.set({ 'n', 'x' }, key, function() log(call) end,
      { buffer = buf, desc = 'Log with ' .. call })
  end

  if ft == 'cs' then
    map('<leader>ll', 'Console.WriteLine')
  else
    map('<leader>ll', 'console.log')
    map('<leader>le', 'yield* Effect.logInfo')
  end
end

return M
