local M = {}

---@param opts? NvimSenseiConfig
function M.setup(opts)
  local config = require("nvim-sensei.config")
  config.setup(opts)

  -- Register keymap to open chat
  local keymap = config.options.keymap or "<leader>ns"
  vim.keymap.set("n", keymap, function()
    M.open()
  end, { silent = true, desc = "Open NvimSensei chat" })
end

---Open the NvimSensei chat window
function M.open()
  local chat = require("nvim-sensei.chat")
  chat.open()
end

return M
