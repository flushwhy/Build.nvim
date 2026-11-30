---@module 'luassert'

local Output = require("build.output")

local function buffer_lines(buf)
  return vim.api.nvim_buf_get_lines(buf, 0, -1, false)
end

local function callback_for(buf, lhs)
  for _, mapping in ipairs(vim.api.nvim_buf_get_keymap(buf, "n")) do
    if mapping.lhs == lhs then
      return mapping.callback
    end
  end
  return nil
end

describe("build.output", function()
  before_each(function()
    Output.close()
  end)

  after_each(function()
    Output.close()
  end)

  it("strips CSI and OSC escape sequences", function()
    local cleaned = Output.strip_ansi("\27[31merror:\27[0m broken\27]0;build\7 done")

    assert.are.equal("error: broken done", cleaned)
    assert.are.equal("plain", Output.strip_ansi("plain"))
    assert.are.equal("", Output.strip_ansi(nil))
  end)

  it("normalises CRLF, expands tabs and strips ANSI in format()", function()
    local formatted = Output.format({
      "first\r\nsecond\tdone",
      "\27[32mok\27[0m\r",
    })

    assert.is_true(vim.deep_equal({ "first", "second    done", "ok" }, formatted))
  end)

  it("keeps the tail of lines that exceed max_width", function()
    assert.is_true(vim.deep_equal({ "6789" }, Output.format({ "0123456789" }, { max_width = 4 })))
    assert.is_true(vim.deep_equal({ "abcdef" }, Output.format("abcdef", { max_width = 10 })))
  end)

  it("builds a title from a build result", function()
    assert.are.equal("build.nvim: output (cargo build, exit 0)", Output.title({ command = "cargo build", code = 0 }))
    assert.are.equal("build.nvim: output (make, exit 1)", Output.title({ command = "make", ok = false }))
    assert.are.equal("build.nvim: output (make, cancelled)", Output.title({ command = "make", cancelled = true }))
  end)

  it("opens a scratch window with the expected buffer options", function()
    local st = Output.open({ "hello" }, { title = "build.nvim: output" })

    assert.is_true(Output.is_open())
    assert.is_not_nil(st)
    assert.is_true(vim.api.nvim_win_is_valid(st.win))
    assert.is_true(vim.api.nvim_buf_is_valid(st.buf))
    assert.are.equal(st.win, Output.get_state().win)
    assert.are.equal(st.buf, Output.get_state().buf)
    assert.are.equal("nofile", vim.bo[st.buf].buftype)
    assert.are.equal("wipe", vim.bo[st.buf].bufhidden)
    assert.is_false(vim.bo[st.buf].swapfile)
    assert.is_false(vim.bo[st.buf].modifiable)
    assert.is_true(vim.deep_equal({ "hello" }, buffer_lines(st.buf)))
  end)

  it("reuses an open panel when opened again", function()
    local first = Output.open({ "first" })
    local second = Output.open({ "second" })

    assert.are.equal(first.win, second.win)
    assert.are.equal(first.buf, second.buf)
    assert.is_true(vim.deep_equal({ "second" }, buffer_lines(first.buf)))
  end)

  it("replaces lines, appends lines and closes the panel", function()
    local st = Output.open({ "one" })

    Output.set_lines({ "two", "three" })
    assert.is_true(vim.deep_equal({ "two", "three" }, buffer_lines(st.buf)))

    Output.append({ "four", "five" })
    assert.is_true(vim.deep_equal({ "two", "three", "four", "five" }, buffer_lines(st.buf)))

    assert.is_true(Output.is_open())
    Output.close()
    assert.is_false(Output.is_open())
    assert.is_nil(Output.get_state())
    assert.is_false(vim.api.nvim_win_is_valid(st.win))
  end)

  it("maps q and Esc to close", function()
    local st = Output.open({ "mapped" })
    local q = callback_for(st.buf, "q")
    local esc = callback_for(st.buf, "\27") or callback_for(st.buf, "<Esc>")

    assert.is_not_nil(q)
    assert.is_not_nil(esc)

    q()
    assert.is_false(Output.is_open())

    esc()
    assert.is_false(Output.is_open())
  end)

  it("ignores set_lines and append while closed", function()
    Output.close()
    Output.set_lines({ "nope" })
    Output.append({ "nope" })

    assert.is_false(Output.is_open())
    assert.is_nil(Output.get_state())
  end)

  it("highlights failures and warnings in the output namespace", function()
    local st = Output.open({ "error: bad", "warning: careful", "fatal: broken", "all good" })
    local ns = vim.api.nvim_get_namespaces()["build.nvim.output"]
    local marks = vim.api.nvim_buf_get_extmarks(st.buf, ns, 0, -1, { details = true })

    local groups = {}
    for _, mark in ipairs(marks) do
      groups[mark[2]] = mark[4].hl_group
    end

    assert.are.equal("BuildNvimFailure", groups[0])
    assert.are.equal("BuildNvimMuted", groups[1])
    assert.are.equal("BuildNvimFailure", groups[2])
    assert.is_nil(groups[3])
  end)
end)
