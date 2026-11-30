---@module 'luassert'

local history = require("build.history")

local function clock()
  return (vim.uv or vim.loop).hrtime() / 1e9
end

local function payload(overrides)
  return vim.tbl_extend("force", {
    command = "make",
    ok = true,
    code = 0,
    elapsed = 1.3,
    cancelled = false,
    output = { "line one", "line two" },
  }, overrides or {})
end

describe("build.history", function()
  before_each(function()
    history.clear()
    history.clear_running()
    history.set_limit(50)
  end)

  it("records compact snapshots", function()
    local before = os.time()
    local entry = history.record(payload())
    local after = os.time()

    assert.are.equal("make", entry.command)
    assert.is_true(entry.ok)
    assert.are.equal(0, entry.code)
    assert.are.equal(1.3, entry.elapsed)
    assert.is_false(entry.cancelled)
    assert.are.equal(2, entry.output_size)
    assert.is_nil(entry.output)
    assert.is_true(entry.time >= before and entry.time <= after)
  end)

  it("returns detached copies from last and all", function()
    local first = history.record(payload({ command = "first" }))
    local second = history.record(payload({ command = "second", ok = false, code = 2 }))

    assert.are.equal(2, history.count())
    assert.are.equal("second", history.last().command)

    local all = history.all()
    assert.are.equal(2, #all)
    assert.are.equal("first", all[1].command)

    all[1].command = "changed"
    local last = history.last()
    last.command = "changed"
    first.command = "changed"
    second.command = "changed"

    assert.are.equal("first", history.all()[1].command)
    assert.are.equal("second", history.last().command)

    history.clear()
    assert.are.equal(0, history.count())
    assert.is_nil(history.last())
  end)

  it("trims to the configured limit", function()
    assert.are.equal(50, history.limit)

    history.set_limit(2)
    for _, command in ipairs({ "a", "b", "c" }) do
      history.record(payload({ command = command }))
    end

    assert.are.equal(2, history.count())
    assert.are.same(
      { "b", "c" },
      vim.tbl_map(function(entry)
        return entry.command
      end, history.all())
    )

    history.set_limit(1)
    assert.are.equal(1, history.count())
    assert.are.equal("c", history.last().command)

    history.set_limit(0)
    history.record(payload())
    assert.are.equal(0, history.count())
  end)

  it("tracks a running session and clears it", function()
    history.set_running({ command = "make -j8", start = clock() - 65 })

    local status = history.status()
    assert.are.equal("running", status.state)
    assert.are.equal("make -j8", status.command)
    assert.is_true(status.elapsed >= 65 and status.elapsed < 70)
    assert.is_nil(status.ok)
    assert.is_true(history.format():match("^build: running make %-j8 %d%d:%d%d$") ~= nil)

    history.clear_running()
    assert.are.equal("idle", history.status().state)
    assert.are.equal("build: idle", history.format())
  end)

  it("falls back to os.clock when a session has no start", function()
    history.set_running({ command = "make" })

    local status = history.status()
    assert.are.equal("running", status.state)
    assert.is_true(type(status.elapsed) == "number" and status.elapsed >= 0)
  end)

  it("formats idle, success, failure, and cancelled states", function()
    assert.are.equal("build: idle", history.format())

    history.record(payload({ elapsed = 1.34 }))
    assert.are.equal("build: ok make 1.3s", history.format())
    assert.are.equal("success", history.status().state)

    history.record(payload({ ok = false, code = 2 }))
    assert.are.equal("build: fail make exit 2", history.format())
    assert.are.equal("failure", history.status().state)

    history.record(payload({ ok = false, code = 130, cancelled = true }))
    assert.are.equal("build: cancelled make", history.format())
    assert.are.equal("cancelled", history.status().state)
  end)

  it("supports the short style", function()
    assert.are.equal("idle", history.format({ style = "short" }))

    history.record(payload())
    assert.are.equal("ok make 1.3s", history.format({ style = "short" }))

    history.record(payload({ ok = false, code = 2, cancelled = true }))
    assert.are.equal("cancelled make", history.format({ style = "short" }))
  end)

  it("truncates long commands", function()
    history.record(payload({ command = "cargo build" }))

    assert.are.equal("build: ok cargo... 1.3s", history.format({ max_command = 8 }))
    assert.are.equal("build: ok car 1.3s", history.format({ max_command = 3 }))
    assert.are.equal("build: ok cargo build 1.3s", history.format({ max_command = 20 }))
  end)

  it("exports detached entries and running state", function()
    history.record(payload())
    history.set_running({ command = "make", start = clock() })

    local snapshot = history.export()
    assert.are.equal(1, #snapshot.entries)
    assert.are.equal("make", snapshot.running.command)

    snapshot.entries[1].command = "changed"
    snapshot.running.command = "changed"

    assert.are.equal("make", history.last().command)
    assert.are.equal("make", history.export().running.command)
    assert.are.equal("running", history.status().state)
  end)
end)
