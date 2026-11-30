---@module 'luassert'

local Tools = require("build.tools")

describe("build.tools", function()
  it("extracts executable from simple commands", function()
    assert.are.equal("make", Tools.executable("make"))
    assert.are.equal("cargo", Tools.executable("cargo build --release"))
  end)

  it("skips leading env assignments", function()
    assert.are.equal("cargo", Tools.executable("FOO=bar BAZ=qux cargo build"))
  end)

  it("skips leading sudo", function()
    assert.are.equal("make", Tools.executable("sudo make install"))
  end)

  it("handles quoted Windows paths", function()
    local cmd = '"C:\\Program Files\\tool\\bin\\tool.exe" build --flag'
    assert.are.equal("C:\\Program Files\\tool\\bin\\tool.exe", Tools.executable(cmd))
  end)

  it("check_command reports missing command", function()
    local result = Tools.check_command("__build_nvim_missing_tool__ --flag")

    assert.is_false(result.ok)
    assert.is_true(result.missing)
    assert.are.equal("__build_nvim_missing_tool__", result.executable)
    assert.are.equal("__build_nvim_missing_tool__", result.name)
  end)

  it("check_commands dedupes by executable", function()
    local results = Tools.check_commands({
      "FOO=1 cargo build",
      "cargo test",
      "make",
    })

    assert.are.equal(2, #results)
    assert.are.equal("cargo", results[1].executable)
    assert.are.equal("make", results[2].executable)
  end)

  it("check_tasks returns missing executable issues", function()
    local original_executable = vim.fn.executable
    vim.fn.executable = function(exe)
      if exe == "__build_nvim_ok_tool__" then
        return 1
      end
      if exe == "__missing_build_tool__" or exe == "__missing_test_tool__" then
        return 0
      end
      return original_executable(exe)
    end

    local ok, err = pcall(function()
      local issues = Tools.check_tasks({
        { name = "build", command = "__missing_build_tool__ build" },
        { name = "ok", command = "__build_nvim_ok_tool__ --flag" },
        { name = "test", command = "sudo __missing_test_tool__ --run" },
      })

      local has_build = false
      local has_test = false
      for _, issue in ipairs(issues) do
        if issue:match("^task build: __missing_build_tool__ not found in PATH$") then
          has_build = true
        end
        if issue:match("^task test: __missing_test_tool__ not found in PATH$") then
          has_test = true
        end
      end

      assert.is_true(has_build)
      assert.is_true(has_test)
      assert.are.equal(2, #issues)
    end)

    vim.fn.executable = original_executable
    if not ok then
      error(err, 0)
    end
  end)

  it("report formats found and missing commands", function()
    local missing = Tools.report("__build_nvim_missing_tool__")
    assert.are.equal("__build_nvim_missing_tool__ is not on $PATH", missing)

    local known = vim.fn.has("win32") == 1 and "cmd /c echo ok" or "/bin/sh -c 'echo ok'"
    local exe = Tools.executable(known)
    if exe and vim.fn.executable(exe) == 1 then
      local msg = Tools.report(known)
      assert.is_true(msg:match("^default command found: ") ~= nil)
    else
      -- Fallback: verify report shape without depending on a specific tool.
      local shape = Tools.report(known)
      assert.is_true(type(shape) == "string")
      assert.is_true(#shape > 0)
    end
  end)

  it("is_available returns boolean", function()
    assert.is_false(Tools.is_available("__build_nvim_missing_tool__"))
    local known = vim.fn.has("win32") == 1 and "cmd" or "/bin/sh"
    if vim.fn.executable(Tools.executable(known) or "") == 1 then
      assert.is_true(Tools.is_available(known))
    else
      assert.is_true(type(Tools.is_available(known)) == "boolean")
    end
  end)
end)
