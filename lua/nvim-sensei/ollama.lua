local M = {}

---Send a chat message to Ollama and stream the response.
---@param messages table[] Array of {role, content} message objects
---@param config NvimSenseiConfig Plugin configuration
---@param on_chunk fun(content: string) Called with each content delta
---@param on_done fun() Called when stream completes
---@param on_error fun(msg: string) Called on error
---@return number|nil job_id The jobstart handle, or nil on failure
function M.send_message(messages, config, on_chunk, on_done, on_error)
  local url = (config.ollama_url or "http://localhost:11434") .. "/api/chat"

  local body = vim.fn.json_encode({
    model = config.model or "llama3.2",
    messages = messages,
    stream = true,
  })

  local stderr_chunks = {}

  local job_id = vim.fn.jobstart({
    "curl",
    "--silent",
    "--show-error",
    "--no-buffer",
    "-X", "POST",
    "-H", "Content-Type: application/json",
    "-d", body,
    url,
  }, {
    stdout_buffered = false,
    stderr_buffered = true,
    on_stdout = function(_, data, _)
      for _, line in ipairs(data) do
        if line ~= "" then
          local ok, decoded = pcall(vim.fn.json_decode, line)
          if ok and decoded then
            if decoded.error then
              vim.schedule(function()
                on_error(decoded.error)
              end)
              return
            end
            if decoded.message and decoded.message.content then
              local content = decoded.message.content
              if content ~= "" then
                vim.schedule(function()
                  on_chunk(content)
                end)
              end
            end
            if decoded.done then
              vim.schedule(function()
                on_done()
              end)
            end
          end
        end
      end
    end,
    on_stderr = function(_, data, _)
      for _, line in ipairs(data) do
        if line ~= "" then
          table.insert(stderr_chunks, line)
        end
      end
    end,
    on_exit = function(_, exit_code, _)
      if exit_code ~= 0 then
        vim.schedule(function()
          local stderr_msg = table.concat(stderr_chunks, "\n")
          if stderr_msg:find("Connection refused") or stderr_msg:find("connect to host") then
            on_error("Ollama not detected. Run `ollama serve` first.")
          elseif stderr_msg ~= "" then
            on_error("Ollama request failed: " .. stderr_msg)
          else
            on_error("Ollama request failed with exit code " .. exit_code)
          end
        end)
      end
    end,
  })

  if job_id == 0 then
    on_error("Failed to start curl: invalid arguments")
    return nil
  elseif job_id == -1 then
    on_error("Failed to start curl: command not found")
    return nil
  end

  return job_id
end

return M
