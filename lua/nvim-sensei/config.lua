local M = {}

---@class NvimSenseiContextConfig
---@field mode? boolean
---@field filetype? boolean
---@field leader? boolean
---@field plugins? boolean
---@field keymaps? boolean
---@field visual_selection? boolean
---@field current_line? boolean
---@field lsp? boolean

---@class NvimSenseiConfig
---@field ollama_url? string
---@field model? string
---@field keymap? string
---@field width? integer
---@field height? integer
---@field system_prompt? string
---@field context? NvimSenseiContextConfig

---@type NvimSenseiConfig
M.defaults = {
  ollama_url = "http://localhost:11434",
  model = "llama3.2",
  keymap = "<leader>ns",
  width = 60,
  height = 40,
  system_prompt = nil,
  context = {
    mode = true,
    filetype = true,
    leader = true,
    plugins = true,
    keymaps = true,
    visual_selection = true,
    current_line = true,
    lsp = true,
  },
}

---@type NvimSenseiConfig
M.options = {}

---@param opts? NvimSenseiConfig
function M.setup(opts)
  M.options = vim.tbl_deep_extend("force", {}, M.defaults, opts or {})
end

return M
