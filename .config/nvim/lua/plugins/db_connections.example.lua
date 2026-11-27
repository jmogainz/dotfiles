-- Template for the private connections file read by plugins/dadbod.lua.
-- Copy to: vim.fn.stdpath("data") .. "/private/db_connections.lua"
-- (e.g. ~/.local/share/nvim/private/db_connections.lua) and fill in real values.
-- That location is outside this repo on purpose. URL-encode special characters
-- in passwords (| -> %7C, ! -> %21, % -> %25, $ -> %24).
return {
  { name = "local_dev", url = "postgresql://user:password@localhost:5432/dbname?sslmode=disable" },
}
