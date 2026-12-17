-- Kitty sends SGR escape sequences; render them in Neovim's terminal emulator.
local source = vim.api.nvim_get_current_buf()
local lines = vim.api.nvim_buf_get_lines(source, 0, -1, false)
local input = table.concat(lines, "\r\n")
local buf = vim.api.nvim_create_buf(false, true)
vim.api.nvim_set_current_buf(buf)
vim.api.nvim_buf_delete(source, { force = true })
vim.o.confirm = false
vim.opt_local.scrollback = 100000
local channel = vim.api.nvim_open_term(buf, {})
vim.api.nvim_chan_send(channel, input)

-- Terminal buffers are padded to the window height; skip that padding on G.
vim.keymap.set("n", "G", function()
  if vim.v.count > 0 then
    vim.cmd("normal! " .. vim.v.count .. "G")
    return
  end
  vim.api.nvim_win_set_cursor(0, { vim.api.nvim_buf_line_count(buf), 0 })
  vim.fn.search([[\S]], "bcW")
end, { buffer = buf, silent = true })
