-- gx-fix.lua — robust "open URL/link under cursor".
--
-- Two problems this works around:
--  1) vim-polyglot (plasticboy/vim-markdown) sets a BUFFER-LOCAL `gx` in markdown
--     -> s:OpenUrlUnderCursor(), whose parser doesn't recognize bare URLs
--     (e.g. Confluence ...?pageId=123) and echoes "The cursor is not on a link."
--     Beaten by the buffer-local map in after/ftplugin/markdown.lua.
--  2) Neovim 0.12-dev (HEAD) built-in gx calls vim.ui._get_urls(), which throws
--     E5108 (assert at runtime/lua/vim/ui.lua:275) whenever a treesitter
--     highlighter is active. The global map below replaces it everywhere.
--
-- Delete this file (and after/ftplugin/markdown.lua) to restore defaults.

local URL_PAT = "https?://[%w%-._~:/%?#%[%]@!$&'()%*%+,;=%%]+"

-- Open the URL under the cursor on the current line.
function _G.GxOpenUnderCursor()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2] + 1
  local init = 1
  while true do
    local s, e = line:find(URL_PAT, init)
    if not s then break end
    if col >= s and col <= e + 1 then
      local url = line:sub(s, e):gsub("[%)%],;%.>]+$", "") -- strip trailing punctuation
      return vim.ui.open(url)
    end
    init = e + 1
  end
  vim.notify("gx: no URL under cursor", vim.log.levels.WARN)
end

-- Open the current visual selection verbatim.
function _G.GxOpenSelection()
  local save = vim.fn.getreg("v")
  vim.cmd('noautocmd normal! gv"vy')
  local sel = (vim.fn.getreg("v") or ""):gsub("%s+", "")
  vim.fn.setreg("v", save)
  if sel ~= "" then
    vim.ui.open(sel)
  else
    vim.notify("gx: empty selection", vim.log.levels.WARN)
  end
end

vim.keymap.set("n", "gx", _G.GxOpenUnderCursor, { desc = "Open URL under cursor" })
vim.keymap.set("x", "gx", _G.GxOpenSelection, { desc = "Open selected URL/path" })
