---@diagnostic disable: lowercase-global

local _MODREV, _SPECREV = "scm", "-1"
rockspec_format = "3.0"
version = _MODREV .. _SPECREV

local user = "flushwhy"
local repo = "Build.nvim"
package = "build.nvim"

description = {
  summary = "Run builds in Neovim with an ASCII animation and a result popup",
  detailed = [[
    build.nvim runs a configurable (or auto-detected) build command
    asynchronously while a floating window animates a flower growing or a
    stickman fight. On completion it shows the result and captured output.
  ]],
  labels = { "neovim", "build", "plugin", "lua" },
  homepage = "https://github.com/" .. user .. "/" .. repo,
  license = "MIT",
}

dependencies = {
  "lua >= 5.1",
}

source = {
  url = "git+https://github.com/" .. user .. "/" .. repo,
}

build = {
  type = "builtin",
}
