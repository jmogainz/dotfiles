-- Minuet: AI ghost-text completion (replaces GitHub Copilot's inline suggestions).
--
-- Provider: OpenCode Go (subscription) via the zen/go chat-completions endpoint.
-- The go endpoint requires an x-opencode-session header, hence the transform below.
-- The API key is read from the environment, or from ~/.hermes/.env when Neovim
-- was not started from a shell that exported it. No key lives in this repo.
--
-- If OpenCode Go is rate limited, `:Minuet change_preset openrouter` switches to
-- the metered OpenRouter deepseek-v4-flash lane and `:Minuet change_preset opencode`
-- flips back.

local function lookup_env(name)
  local value = vim.env[name]
  if value and value ~= '' then
    return value
  end
  local path = vim.fn.expand '~/.hermes/.env'
  if vim.fn.filereadable(path) == 0 then
    return nil
  end
  for _, line in ipairs(vim.fn.readfile(path)) do
    local key, val = line:match '^%s*([%w_]+)%s*=%s*(.-)%s*$'
    if key == name and val ~= '' then
      val = val:gsub('^["\']', ''):gsub('["\']$', '')
      vim.env[name] = val
      return val
    end
  end
  return nil
end

local function env_api_key(name)
  return function()
    return lookup_env(name) or ''
  end
end

-- OpenCode Go keys rotate in Hermes' credential pool (~/.hermes/auth.json).
-- Use the first non-exhausted pooled key for this provider, so completions keep
-- working when one subscription is capped or a new key is added. Falls back to
-- OPENCODE_GO_API_KEY from the environment / ~/.hermes/.env.
local cached_key, cached_at = nil, 0

local function pooled_opencode_key()
  local fd = io.open(vim.fn.expand '~/.hermes/auth.json', 'r')
  if not fd then
    return nil
  end
  local ok, data = pcall(vim.json.decode, fd:read '*a')
  fd:close()
  if not ok or type(data) ~= 'table' then
    return nil
  end
  local pool = (data.credential_pool or {})['opencode-go']
  if type(pool) ~= 'table' then
    return nil
  end
  local best
  for _, entry in ipairs(pool) do
    local token = entry.access_token
    if type(token) == 'string' and #token > 20 and entry.last_status ~= 'exhausted' then
      if not best or (entry.priority or 99) < (best.priority or 99) then
        best = entry
      end
    end
  end
  return best and best.access_token or nil
end

local function opencode_api_key()
  if cached_key and (os.time() - cached_at) < 60 then
    return cached_key
  end
  cached_key = pooled_opencode_key() or lookup_env 'OPENCODE_GO_API_KEY' or ''
  cached_at = os.time()
  return cached_key
end

local opencode_session = 'nvim-' .. vim.fn.getpid()

-- Guarded so a fresh clone (before the plugin is on the runtimepath) does not
-- break startup; run :PackerInstall once and reopen Neovim.
if not pcall(require, 'minuet') then
  vim.notify('minuet-ai.nvim missing, run :PackerInstall', vim.log.levels.WARN)
  return
end

require('minuet').setup {
  provider = 'openai_compatible',
  provider_options = {
    openai_compatible = {
      model = 'deepseek-v4.1-flash',
      end_point = 'https://opencode.ai/zen/go/v1/chat/completions',
      api_key = opencode_api_key,
      name = 'OpenCode Go',
      stream = true,
      optional = {
        max_tokens = 128,
        thinking = { type = 'disabled' },
      },
      transform = {
        function(data)
          data.headers['x-opencode-session'] = opencode_session
          return data
        end,
      },
    },
  },
  presets = {
    opencode = {
      provider = 'openai_compatible',
      provider_options = {
        openai_compatible = {
          model = 'deepseek-v4.1-flash',
          end_point = 'https://opencode.ai/zen/go/v1/chat/completions',
          api_key = opencode_api_key,
          name = 'OpenCode Go',
        },
      },
    },
    openrouter = {
      provider = 'openai_compatible',
      provider_options = {
        openai_compatible = {
          model = 'deepseek/deepseek-v4-flash',
          end_point = 'https://openrouter.ai/api/v1/chat/completions',
          api_key = env_api_key 'OPENROUTER_API_KEY',
          name = 'OpenRouter',
        },
      },
    },
  },
  virtualtext = {
    auto_trigger_ft = { '*' },
    keymap = {
      accept = '<C-l>',
      accept_word = '<M-u>',
      next = '<M-]>',
      prev = '<M-[>',
      dismiss = '<C-]>',
    },
  },
  debounce = 400,
  throttle = 1000,
  request_timeout = 4,
  context_window = 12000,
  n_completions = 1,
  notify = 'warn',
}

-- Ghost text styling, matching github/copilot.vim exactly.
-- copilot.vim ships `hi def CopilotSuggestion guifg=#808080 ctermfg=244`, no
-- italic, and dracula does not override it, so that is what you were looking at.
-- Minuet's default link to `Comment` resolves to #9B9EA4 here, which is why it
-- read as normal text.
local ghost = { fg = '#808080', ctermfg = 244 }
vim.api.nvim_set_hl(0, 'MinuetVirtualText', ghost)
vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('minuet_ghost_hl', { clear = true }),
  callback = function()
    vim.api.nvim_set_hl(0, 'MinuetVirtualText', ghost)
  end,
})

-- Short aliases for `:Minuet virtualtext {enable,disable,toggle}`.
for name, action in pairs {
  MinuetOff = 'disable_auto_trigger',
  MinuetOn = 'enable_auto_trigger',
  MinuetToggle = 'toggle_auto_trigger',
} do
  vim.api.nvim_create_user_command(name, function()
    local vt = require('minuet.virtualtext')
    if vt.action and vt.action[action] then
      vt.action[action]()
    else
      vim.notify('minuet: action ' .. action .. ' not found', vim.log.levels.WARN)
    end
  end, { desc = 'Minuet virtual text: ' .. action })
end
