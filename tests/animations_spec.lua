---@module 'luassert'

local Animations = require("build.animations")

describe("build.animations", function()
  it("ships the built-in scenes", function()
    assert.are.equal(7, #Animations.scenes.flower)
    assert.are.equal(6, #Animations.scenes.stickman)
    assert.are.equal(9, #Animations.scenes.jet)
    assert.are.equal(8, #Animations.scenes.rocket)
    assert.are.equal(8, #Animations.scenes.rain)
    assert.are.equal(8, #Animations.scenes.coffee)
    assert.is_true(#Animations.scenes.asciimation >= 6)
  end)

  it("picks and resolves a random built-in scene", function()
    local names = Animations.names()
    assert.is_true(vim.tbl_contains(names, "random"))

    local picked = Animations.random_scene()
    assert.is_true(vim.tbl_contains(names, picked))

    local frames = Animations.resolve("random")
    assert.is_true(type(frames) == "table")
    assert.is_true(#frames > 0)
  end)

  it("pads lines inside every frame to a common width", function()
    local frames = Animations.normalize({
      { "a", "long line" },
      { "xyz" },
    })

    assert.are.equal(9, #frames[1][1])
    assert.are.equal(9, #frames[1][2])
    assert.are.equal(9, #frames[2][1])
  end)

  it("resolves built-in scenes", function()
    local frames = Animations.resolve("flower")

    assert.are.equal(7, #frames)
    assert.are.equal(7, #frames[1])
  end)

  it("accepts custom frames and factory functions", function()
    local frames = Animations.resolve({
      { "  (*)  ", "   |   " },
      { "  ( )  ", "   |   " },
    })

    assert.are.equal(2, #frames)
    assert.are.equal(7, #frames[1][1])

    local generated = Animations.resolve(function()
      return { { "generated" } }
    end)
    assert.are.equal("generated", generated[1][1])
  end)

  it("treats a flat line list as a single frame", function()
    local frames = Animations.resolve({ "one", "two" })

    assert.are.equal(1, #frames)
    assert.are.equal(2, #frames[1])
  end)

  it("returns nil when animation is disabled", function()
    assert.is_nil(Animations.resolve("none"))
    assert.is_nil(Animations.resolve(nil))
  end)

  it("loads scene modules with valid frames", function()
    local files = vim.fn.globpath("lua/build/scenes", "*.lua", true, true)
    for _, file in ipairs(files) do
      local name = vim.fn.fnamemodify(file, ":t:r")
      local scene = require("build.scenes." .. name)

      assert.is_true(type(scene) == "table")
      assert.is_true(#scene > 0)
      assert.are.equal(#scene, #Animations.normalize(scene))
    end
  end)
end)
