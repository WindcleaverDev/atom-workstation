-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here
-- -- ATOM: Toggle integrated terminal
vim.keymap.set({ "n", "t" }, "<M-t>", function()
  Snacks.terminal.toggle()
end, { desc = "Toggle ATOM Terminal" })
