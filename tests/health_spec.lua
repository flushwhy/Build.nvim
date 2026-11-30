---@module 'luassert'

local Build = require("build")
local Health = require("build.health")

describe("build.health", function()
  it("does not crash when setup() has not been called", function()
    Build.did_setup = false

    assert.has_no.errors(function()
      Health.check()
    end)
  end)

  it("runs clean with the default config", function()
    Build.setup({ keymap = false })
    Build.did_setup = true

    assert.has_no.errors(function()
      Health.check()
    end)
  end)

  it("runs clean with custom detection and animations", function()
    Build.setup({
      keymap = false,
      animation = { { "custom" } },
      detect = { { "__missing__", "nope" } },
    })
    Build.did_setup = true

    assert.has_no.errors(function()
      Health.check()
    end)
  end)
end)
