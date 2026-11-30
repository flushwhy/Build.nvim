---@module 'luassert'

local scene_names = { "rust", "odin", "go", "javascript", "python" }

describe("language scenes", function()
  for _, name in ipairs(scene_names) do
    it("has valid frames for " .. name, function()
      local frames = require("build.scenes." .. name)

      assert.is_true(type(frames) == "table")
      assert.is_true(#frames >= 5)

      local line_count
      local width
      for _, frame in ipairs(frames) do
        assert.is_true(type(frame) == "table")
        assert.is_true(#frame >= 6)
        if line_count == nil then
          line_count = #frame
        end
        assert.are.equal(line_count, #frame)

        for _, line in ipairs(frame) do
          assert.is_true(type(line) == "string")
          assert.is_true(#line <= 40)
          if width == nil then
            width = #line
          end
          assert.are.equal(width, #line)

          for i = 1, #line do
            assert.is_true(line:byte(i) < 128)
          end
        end
      end
    end)
  end
end)
