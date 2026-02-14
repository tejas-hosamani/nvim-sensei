local M = {}

---Get current Neovim mode
---@return string
local function get_mode()
  local mode_info = vim.api.nvim_get_mode()
  return mode_info.mode
end

---Get current buffer filetype
---@return string
local function get_filetype()
  return vim.bo.filetype
end

---Get leader key
---@return string
local function get_leader()
  local leader = vim.g.mapleader
  if leader == nil or leader == "" then
    return "\\"
  end
  return leader
end

---Get installed plugin names by scanning lazy.nvim or packer
---@return string[]
local function get_plugins()
  -- Try lazy.nvim first
  local ok_lazy, lazy = pcall(require, "lazy")
  if ok_lazy and lazy.plugins then
    local names = {}
    for _, plugin in ipairs(lazy.plugins()) do
      names[#names + 1] = plugin.name or plugin[1] or "unknown"
    end
    return names
  end

  -- Try packer
  local ok_packer, packer_plugins_table = pcall(function()
    return _G.packer_plugins
  end)
  if ok_packer and packer_plugins_table then
    local names = {}
    for name, _ in pairs(packer_plugins_table) do
      names[#names + 1] = name
    end
    return names
  end

  return {}
end

---Get user keymaps for relevant modes
---@return string[]
local function get_keymaps()
  local modes = { "n", "v", "i" }
  local result = {}
  for _, mode in ipairs(modes) do
    local maps = vim.api.nvim_get_keymap(mode)
    for _, map in ipairs(maps) do
      if map.lhs then
        result[#result + 1] = string.format("[%s] %s -> %s", mode, map.lhs, map.rhs or map.callback and "<callback>" or "")
      end
    end
  end
  return result
end

---Get visual selection text
---@return string|nil
local function get_visual_selection()
  local mode = vim.api.nvim_get_mode().mode
  if mode ~= "v" and mode ~= "V" and mode ~= "\22" then
    return nil
  end

  local start_pos = vim.fn.getpos("v")
  local end_pos = vim.fn.getpos(".")
  local start_line = start_pos[2]
  local end_line = end_pos[2]

  if start_line > end_line then
    start_line, end_line = end_line, start_line
  end

  local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)
  if #lines == 0 then
    return nil
  end

  return table.concat(lines, "\n")
end

---Get current line and cursor position
---@return string, integer[]
local function get_current_line()
  local line = vim.api.nvim_get_current_line()
  local cursor = vim.api.nvim_win_get_cursor(0)
  return line, cursor
end

---Check LSP availability
---@return string[]
local function get_lsp_clients()
  local clients = vim.lsp.get_clients({ bufnr = 0 })
  local names = {}
  for _, client in ipairs(clients) do
    names[#names + 1] = client.name
  end
  return names
end

---Collect editor context and return formatted string
---@param config NvimSenseiConfig
---@return string
function M.collect(config)
  local ctx = config.context or {}
  local parts = { "[Editor Context]" }

  if ctx.mode ~= false then
    parts[#parts + 1] = "Mode: " .. get_mode()
  end

  if ctx.filetype ~= false then
    parts[#parts + 1] = "Filetype: " .. get_filetype()
  end

  if ctx.leader ~= false then
    parts[#parts + 1] = "Leader: " .. get_leader()
  end

  if ctx.plugins ~= false then
    local plugins = get_plugins()
    if #plugins > 0 then
      parts[#parts + 1] = "Plugins: " .. table.concat(plugins, ", ")
    else
      parts[#parts + 1] = "Plugins: (none detected)"
    end
  end

  if ctx.keymaps ~= false then
    local keymaps = get_keymaps()
    if #keymaps > 0 then
      -- Limit to avoid huge context
      local max_keymaps = 50
      local display = {}
      for i = 1, math.min(#keymaps, max_keymaps) do
        display[#display + 1] = keymaps[i]
      end
      parts[#parts + 1] = "Keymaps (" .. #keymaps .. " total):\n" .. table.concat(display, "\n")
    end
  end

  if ctx.visual_selection ~= false then
    local selection = get_visual_selection()
    if selection then
      parts[#parts + 1] = "Visual Selection:\n" .. selection
    end
  end

  if ctx.current_line ~= false then
    local line, cursor = get_current_line()
    parts[#parts + 1] = "Current Line: " .. line
    parts[#parts + 1] = "Cursor Position: line " .. cursor[1] .. ", col " .. cursor[2]
  end

  if ctx.lsp ~= false then
    local lsp_clients = get_lsp_clients()
    if #lsp_clients > 0 then
      parts[#parts + 1] = "LSP Clients: " .. table.concat(lsp_clients, ", ")
    else
      parts[#parts + 1] = "LSP: not active"
    end
  end

  return table.concat(parts, "\n")
end

return M
