-- Runs AFTER vim-polyglot (vim-markdown)'s ftplugin, so this buffer-local `gx`
-- overrides its s:OpenUrlUnderCursor() (which fails on bare URLs and echoes
-- "The cursor is not on a link."). Opener defined in plugin/gx-fix.lua.
if type(_G.GxOpenUnderCursor) == "function" then
  vim.keymap.set("n", "gx", _G.GxOpenUnderCursor, { buffer = true, desc = "Open URL under cursor" })
  vim.keymap.set("x", "gx", _G.GxOpenSelection, { buffer = true, desc = "Open selected URL/path" })
end
