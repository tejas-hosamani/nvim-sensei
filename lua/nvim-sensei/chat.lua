local M = {}

---@type integer|nil
local chat_buf = nil
---@type integer|nil
local chat_win = nil
---@type table[]
local chat_history = {}
---@type boolean
local is_loading = false
---@type integer|nil
local current_job = nil

---Check if the chat window is currently open and valid
---@return boolean
local function is_open()
  return chat_win ~= nil
    and vim.api.nvim_win_is_valid(chat_win)
    and chat_buf ~= nil
    and vim.api.nvim_buf_is_valid(chat_buf)
end

---Append lines to the chat buffer
---@param lines string[]
local function buf_append(lines)
  if not chat_buf or not vim.api.nvim_buf_is_valid(chat_buf) then
    return
  end
  vim.bo[chat_buf].modifiable = true
  local line_count = vim.api.nvim_buf_line_count(chat_buf)
  -- If buffer has only one empty line, replace it
  if line_count == 1 then
    local first = vim.api.nvim_buf_get_lines(chat_buf, 0, 1, false)
    if first[1] == "" then
      vim.api.nvim_buf_set_lines(chat_buf, 0, 1, false, lines)
      vim.bo[chat_buf].modifiable = false
      return
    end
  end
  vim.api.nvim_buf_set_lines(chat_buf, line_count, line_count, false, lines)
  vim.bo[chat_buf].modifiable = false
end

---Scroll the window to the bottom
local function scroll_to_bottom()
  if not is_open() then
    return
  end
  local line_count = vim.api.nvim_buf_line_count(chat_buf)
  vim.api.nvim_win_set_cursor(chat_win, { line_count, 0 })
end

---Render the full chat history into the buffer
local function render_history()
  if not chat_buf or not vim.api.nvim_buf_is_valid(chat_buf) then
    return
  end
  vim.bo[chat_buf].modifiable = true
  local lines = {}
  for _, msg in ipairs(chat_history) do
    if msg.role == "user" then
      lines[#lines + 1] = ""
      lines[#lines + 1] = "> " .. msg.content
      lines[#lines + 1] = ""
    elseif msg.role == "assistant" then
      -- Split multi-line responses
      for line in msg.content:gmatch("[^\n]*") do
        lines[#lines + 1] = line
      end
      lines[#lines + 1] = ""
    end
  end
  -- Remove leading empty line if present
  if #lines > 0 and lines[1] == "" then
    table.remove(lines, 1)
  end
  if #lines == 0 then
    lines = { "" }
  end
  vim.api.nvim_buf_set_lines(chat_buf, 0, -1, false, lines)
  vim.bo[chat_buf].modifiable = false
end

---Append a streaming chunk to the last line of the buffer
---@param chunk string
local function append_chunk(chunk)
  if not chat_buf or not vim.api.nvim_buf_is_valid(chat_buf) then
    return
  end
  vim.bo[chat_buf].modifiable = true

  -- Split chunk by newlines
  local parts = vim.split(chunk, "\n", { plain = true })

  if #parts == 0 then
    vim.bo[chat_buf].modifiable = false
    return
  end

  local line_count = vim.api.nvim_buf_line_count(chat_buf)
  local last_line = vim.api.nvim_buf_get_lines(chat_buf, line_count - 1, line_count, false)[1] or ""

  -- Append first part to last line
  vim.api.nvim_buf_set_lines(chat_buf, line_count - 1, line_count, false, { last_line .. parts[1] })

  -- Add remaining parts as new lines
  if #parts > 1 then
    local new_lines = {}
    for i = 2, #parts do
      new_lines[#new_lines + 1] = parts[i]
    end
    line_count = vim.api.nvim_buf_line_count(chat_buf)
    vim.api.nvim_buf_set_lines(chat_buf, line_count, line_count, false, new_lines)
  end

  vim.bo[chat_buf].modifiable = false
  scroll_to_bottom()
end

---Remove the "...thinking..." indicator from the buffer
local function remove_thinking_indicator()
  if not chat_buf or not vim.api.nvim_buf_is_valid(chat_buf) then
    return
  end
  vim.bo[chat_buf].modifiable = true
  local line_count = vim.api.nvim_buf_line_count(chat_buf)
  for i = line_count, 1, -1 do
    local line = vim.api.nvim_buf_get_lines(chat_buf, i - 1, i, false)[1]
    if line == "...thinking..." then
      vim.api.nvim_buf_set_lines(chat_buf, i - 1, i, false, { "" })
      break
    end
  end
  vim.bo[chat_buf].modifiable = false
end

---Send a question to Ollama and stream response to the buffer
---@param question string
local function send_question(question)
  if is_loading then
    return
  end

  local config = require("nvim-sensei.config").options
  local context_mod = require("nvim-sensei.context")
  local prompt_mod = require("nvim-sensei.prompt")
  local ollama = require("nvim-sensei.ollama")

  -- Add user message to history and render
  chat_history[#chat_history + 1] = { role = "user", content = question }
  render_history()

  -- Show thinking indicator
  buf_append({ "...thinking..." })
  scroll_to_bottom()
  is_loading = true

  -- Build messages
  local context_string = context_mod.collect(config)
  local system_prompt = prompt_mod.build_system_prompt(context_string, config)
  local messages = prompt_mod.format_messages(system_prompt, chat_history, question)

  local response_text = ""
  local first_chunk = true

  current_job = ollama.send_message(messages, config, function(chunk)
    -- on_chunk
    if first_chunk then
      remove_thinking_indicator()
      first_chunk = false
    end
    response_text = response_text .. chunk
    append_chunk(chunk)
  end, function()
    -- on_done
    is_loading = false
    current_job = nil
    if response_text ~= "" then
      chat_history[#chat_history + 1] = { role = "assistant", content = response_text }
    end
    -- Add trailing empty line for spacing
    buf_append({ "" })
    scroll_to_bottom()
  end, function(err)
    -- on_error
    is_loading = false
    current_job = nil
    remove_thinking_indicator()
    buf_append({ "Error: " .. err, "" })
    scroll_to_bottom()
  end)
end

---Prompt the user for input and send it
local function prompt_input()
  vim.ui.input({ prompt = "Ask: " }, function(input)
    if input and input ~= "" then
      send_question(input)
    end
  end)
end

---Close the chat window
function M.close()
  if current_job then
    vim.fn.jobstop(current_job)
    current_job = nil
    is_loading = false
  end
  if chat_win and vim.api.nvim_win_is_valid(chat_win) then
    vim.api.nvim_win_close(chat_win, true)
  end
  chat_win = nil
  chat_buf = nil
end

---Open the floating chat window
function M.open()
  -- If already open, focus it
  if is_open() then
    vim.api.nvim_set_current_win(chat_win)
    prompt_input()
    return
  end

  local config = require("nvim-sensei.config").options

  -- Calculate dimensions
  local editor_width = vim.o.columns
  local editor_height = vim.o.lines
  local width = math.floor(editor_width * (config.width or 60) / 100)
  local height = math.floor(editor_height * (config.height or 40) / 100)
  local col = math.floor((editor_width - width) / 2)
  local row = math.floor((editor_height - height) / 2)

  -- Create scratch buffer
  chat_buf = vim.api.nvim_create_buf(false, true)
  vim.bo[chat_buf].buftype = "nofile"
  vim.bo[chat_buf].bufhidden = "wipe"
  vim.bo[chat_buf].swapfile = false
  vim.bo[chat_buf].filetype = "markdown"

  -- Create floating window
  chat_win = vim.api.nvim_open_win(chat_buf, true, {
    relative = "editor",
    width = width,
    height = height,
    col = col,
    row = row,
    style = "minimal",
    border = "rounded",
    title = " NvimSensei ",
    title_pos = "center",
  })

  -- Window options
  vim.wo[chat_win].wrap = true
  vim.wo[chat_win].linebreak = true
  vim.wo[chat_win].cursorline = false

  -- Render existing history if any
  render_history()

  -- Set buffer keymaps
  local buf = chat_buf
  vim.keymap.set("n", "q", function()
    M.close()
  end, { buffer = buf, silent = true })
  vim.keymap.set("n", "<Esc>", function()
    M.close()
  end, { buffer = buf, silent = true })
  vim.keymap.set("n", "<CR>", function()
    prompt_input()
  end, { buffer = buf, silent = true })

  -- Make buffer read-only
  vim.bo[chat_buf].modifiable = false

  -- Auto-close when buffer is wiped
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = chat_buf,
    once = true,
    callback = function()
      chat_win = nil
      chat_buf = nil
    end,
  })

  -- Prompt for first question
  prompt_input()
end

---Get chat history (for use by other modules)
---@return table[]
function M.get_history()
  return chat_history
end

---Clear chat history
function M.clear_history()
  chat_history = {}
end

return M
