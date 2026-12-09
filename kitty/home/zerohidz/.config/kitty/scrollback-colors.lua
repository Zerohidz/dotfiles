-- Kitty sends SGR escape sequences; render them in Neovim's terminal emulator.
local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
local input = table.concat(lines, "\r\n")
local buf = vim.api.nvim_create_buf(false, true)
vim.api.nvim_set_current_buf(buf)
vim.opt_local.scrollback = 100000
local channel = vim.api.nvim_open_term(buf, {})
vim.api.nvim_chan_send(channel, input)
