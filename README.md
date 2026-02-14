# nvim-sensei

A Neovim plugin that connects to a local [Ollama](https://ollama.com) instance to answer your Neovim questions in a floating chat window. Get concise, actionable answers without leaving your editor.

Answers are context-aware — the plugin reads your current mode, filetype, installed plugins, leader key, and more to give you personalized responses instead of generic ones.

![alt text](./images/screenshot.png)

## Requirements

- Neovim >= 0.9
- [Ollama](https://ollama.com) running locally (`ollama serve`)
- A model pulled in Ollama (e.g. `ollama pull llama3`)

## Installation

### [lazy.nvim](https://github.com/folke/lazy.nvim)

```lua
{
  "tejas-hosamani/nvim-sensei",
  config = function()
    require("nvim-sensei").setup({
      model = "llama3", -- set to whatever model you have in Ollama
    })
  end,
}
```

### [packer.nvim](https://github.com/wbthomason/packer.nvim)

```lua
use {
  "tejas-hosamani/nvim-sensei",
  config = function()
    require("nvim-sensei").setup({
      model = "llama3",
    })
  end,
}
```

## Usage

| Action               | Key / Command           |
| -------------------- | ----------------------- |
| Open chat            | `<leader>ns`            |
| Ask another question | `<CR>` (in chat window) |
| Close chat           | `<Esc>` or `q`          |
| Open chat (command)  | `:NvimSensei`           |

1. Press `<leader>ns` to open the chat
2. Type your question (e.g. "how do I delete a word?")
3. Get a short, actionable answer streamed in real-time

The chat remembers your conversation within the session, so you can ask follow-up questions.

## What makes it context-aware?

On every question, the plugin collects and sends to your **local** Ollama instance:

- **Current mode** — normal, visual, insert
- **Filetype** — answers differ for Python vs Lua vs markdown
- **Leader key** — shows your actual keybindings (e.g. `<Space>ns` not `\ns`)
- **Installed plugins** — suggests telescope commands if you have telescope, etc.
- **User keymaps** — avoids suggesting bindings that conflict with yours
- **Visual selection** — if you select text and ask a question, it's about that text
- **Current line & cursor** — helps with "what does this line do?" questions
- **LSP status** — suggests LSP actions when available

All context stays local. Nothing leaves your machine.

## Configuration

All options with their defaults:

```lua
require("nvim-sensei").setup({
  ollama_url = "http://localhost:11434",  -- Ollama endpoint
  model = "llama3.2",                     -- Ollama model to use
  keymap = "<leader>ns",                  -- Keybinding to open chat
  width = 60,                             -- Popup width (% of editor)
  height = 40,                            -- Popup height (% of editor)
  system_prompt = nil,                    -- Override the default system prompt
  context = {
    mode = true,                          -- Include current mode
    filetype = true,                      -- Include buffer filetype
    leader = true,                        -- Include leader key
    plugins = true,                       -- Include installed plugin list
    keymaps = true,                       -- Include user keymaps
    visual_selection = true,              -- Include visual selection
    current_line = true,                  -- Include current line & cursor
    lsp = true,                           -- Include LSP client info
  },
})
```

### Disabling context

To disable specific context (e.g. if keymaps make the prompt too large):

```lua
require("nvim-sensei").setup({
  model = "llama3",
  context = {
    keymaps = false,
  },
})
```

## How it works

```
You ask a question
    ↓
Plugin collects editor context (mode, filetype, plugins, etc.)
    ↓
Builds a system prompt with context injected
    ↓
Sends to local Ollama via /api/chat (streaming)
    ↓
Response streams into the floating window in real-time
```

## License

MIT
