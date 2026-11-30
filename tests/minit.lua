#!/usr/bin/env -S nvim -l

-- tests/minit.lua bootstraps an isolated Neovim environment and runs the
-- specs in this directory with mini.test.
--
-- The harness intentionally installs mini.test with git and uses its built-in
-- assertions, so running the suite does not require luarocks/hererocks.
--
-- Run locally with:
--   nvim -l tests/minit.lua --minitest

vim.env.LAZY_STDPATH = ".tests"

local uv = vim.uv or vim.loop
local cwd = assert(uv.cwd())
local root = vim.fn.fnamemodify(vim.env.LAZY_STDPATH, ":p"):gsub("[\\/]$", "")
local data = root .. "/data"
local mini_test = data .. "/lazy/mini.test"

vim.env.XDG_CONFIG_HOME = root .. "/config"
vim.env.XDG_DATA_HOME = data
vim.env.XDG_STATE_HOME = root .. "/state"
vim.env.XDG_CACHE_HOME = root .. "/cache"

if vim.fn.isdirectory(mini_test) == 0 then
  vim.fn.mkdir(vim.fn.fnamemodify(mini_test, ":h"), "p")
  local ok, out = pcall(vim.fn.system, {
    "git",
    "clone",
    "--filter=blob:none",
    "--depth=1",
    "https://github.com/echasnovski/mini.test.git",
    mini_test,
  })
  if not ok or vim.v.shell_error ~= 0 then
    error(("failed to install mini.test: %s"):format(out or "unknown error"))
  end
end

vim.opt.rtp:prepend(mini_test)
package.path = table.concat({
  cwd .. "/lua/?.lua",
  cwd .. "/lua/?/init.lua",
  cwd .. "/tests/?.lua",
  package.path,
}, ";")

local args = {}
for _, a in ipairs(_G.arg or {}) do
  if a ~= "--minitest" and a ~= "--busted" then
    table.insert(args, a)
  end
end
_G.arg = args

local Test = require("mini.test")
local expect = Test.expect
local raw_assert = assert

local function equal(actual, expected)
  expect.equality(actual, expected)
end

local function has_no_errors(fn)
  local ok, err = pcall(fn)
  if not ok then
    error(err, 0)
  end
end

local assertions = {
  are = { equal = equal, same = equal },
  is_true = function(value)
    equal(value, true)
  end,
  is_false = function(value)
    equal(value, false)
  end,
  is_nil = function(value)
    equal(value, nil)
  end,
  is_not_nil = function(value)
    expect.no_equality(nil, value)
  end,
  has_no_errors = has_no_errors,
  has_no = { errors = has_no_errors },
}

assertions.__call = function(_, value, ...)
  return raw_assert(value, ...)
end
assertions.__index = assertions
assert = setmetatable(assertions, assertions)

Test.setup({
  collect = {
    find_files = function()
      return #_G.arg > 0 and _G.arg or vim.fn.globpath("tests", "**/*_spec.lua", true, true)
    end,
  },
})

Test.run()
