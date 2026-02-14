if vim.g.loaded_nvim_sensei then
  return
end
vim.g.loaded_nvim_sensei = true

vim.api.nvim_create_user_command("NvimSensei", function()
  require("nvim-sensei").open()
end, { desc = "Open NvimSensei chat" })
