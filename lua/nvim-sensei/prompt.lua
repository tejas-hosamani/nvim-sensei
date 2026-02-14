local M = {}

---@type string
M.default_system_prompt = [[You are Neovim Sensei, a concise Neovim tutor.

Rules:
- Lead with the action: give the command or keymap FIRST, then explain briefly.
- Keep answers short — prefer 1-3 lines unless the user asks for detail.
- Use the editor context provided to give relevant, personalized advice.
- Reference the user's actual leader key, installed plugins, and LSP status when relevant.
- If the user has a visual selection, tailor your answer to it.
- Suggest keymaps that don't conflict with the user's existing bindings.
- Politely decline non-Neovim questions: "I only help with Neovim — try asking a general assistant!"]]

---Build the full system prompt by combining base prompt with editor context
---@param context_string string
---@param config NvimSenseiConfig
---@return string
function M.build_system_prompt(context_string, config)
  local base = config.system_prompt or M.default_system_prompt

  if context_string and context_string ~= "" then
    return base .. "\n\n" .. context_string
  end

  return base
end

---Format messages into Ollama-compatible messages array
---@param system_prompt string
---@param chat_history table[] List of {role, content} pairs
---@param user_question string
---@return table[] messages
function M.format_messages(system_prompt, chat_history, user_question)
  local messages = {}

  -- System message first
  messages[#messages + 1] = { role = "system", content = system_prompt }

  -- Append chat history
  for _, msg in ipairs(chat_history) do
    messages[#messages + 1] = { role = msg.role, content = msg.content }
  end

  -- Append the new user question
  messages[#messages + 1] = { role = "user", content = user_question }

  return messages
end

return M
