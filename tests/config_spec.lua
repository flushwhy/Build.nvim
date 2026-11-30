---@module 'luassert'

local Config = require("build.config")

describe("build.config", function()
  before_each(function()
    Config.reset()
  end)

  it("exposes the documented defaults", function()
    assert.are.equal("make", Config.defaults.command)
    assert.is_false(Config.defaults.detect)
    assert.are.equal("flower", Config.defaults.animation)
    assert.are.equal(8, Config.defaults.fps)
    assert.are.equal(2500, Config.defaults.min_duration)
    assert.is_true(Config.defaults.random_start)
    assert.is_true(Config.defaults.project_config)
    assert.is_true(Config.defaults.tasks)
    assert.is_false(Config.defaults.output_on_failure)
    assert.are.equal(50, Config.defaults.history_limit)
  end)

  it("merges user options over defaults", function()
    Config.setup({ command = "cargo build", fps = 20, detect = true })

    assert.are.equal("cargo build", Config.options.command)
    assert.is_true(Config.options.detect)
    assert.are.equal("flower", Config.options.animation)
  end)

  it("clamps numeric options", function()
    Config.setup({ fps = 500, min_duration = -1, tail_lines = 0, history_limit = 999 })

    assert.are.equal(60, Config.options.fps)
    assert.are.equal(0, Config.options.min_duration)
    assert.are.equal(1, Config.options.tail_lines)
    assert.are.equal(500, Config.options.history_limit)
  end)

  it("accepts registered scene names", function()
    Config.setup({ animation = "rust" })

    assert.are.equal("rust", Config.options.animation)
  end)

  it("falls back to flower for unknown animation names", function()
    assert.has_no.errors(function()
      Config.setup({ animation = "bogus" })
    end)
    assert.are.equal("flower", Config.options.animation)
  end)

  it("resets to defaults", function()
    Config.setup({ command = "npm run build" })
    Config.reset()

    assert.are.equal("make", Config.options.command)
  end)
end)
