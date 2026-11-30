local M = {}

---@class build.output.State
---@field win integer
---@field buf integer

local ns = vim.api.nvim_create_namespace("build.nvim.output")
---@type build.output.State?
local state = nil

local TAB_WIDTH = 4

local function define_highlights()
  vim.api.nvim_set_hl(0, "BuildNvimFailure", { default = true, fg = "#f7768e", bold = true })
  vim.api.nvim_set_hl(0, "BuildNvimMuted", { default = true, fg = "#6c7086" })
end

--- Remove CSI (e.g. `\27[31m`) and OSC (e.g. `\27]0;title\7`) escape sequences.
function M.strip_ansi(line)
  line = tostring(line or "")

  -- OSC: ESC ] ... BEL, and ESC ] ... ESC backslash.
  line = line:gsub("\27%][^\7]*\7", "")
  line = line:gsub("\27%][^\27]*\27\\", "")
  -- CSI: ESC [ digits/;/? ... final byte (colours, cursor moves, erases, ...).
  line = line:gsub("\27%[[%d;?]*[@-~]", "")

  return line
end

local function split_lines(lines)
  local out = {}

  if type(lines) == "string" then
    lines = { lines }
  end
  if type(lines) ~= "table" then
    return out
  end

  for _, value in ipairs(lines) do
    local text = tostring(value)
    local parts = vim.split(text, "\r?\n")
    if text:match("\r?\n$") and parts[#parts] == "" then
      parts[#parts] = nil
    end
    vim.list_extend(out, parts)
  end

  return out
end

--- Normalise raw build output into displayable lines.
function M.format(lines, opts)
  opts = opts or {}

  local max_width = tonumber(opts.max_width)
  if max_width then
    max_width = math.floor(max_width)
  end

  local out = {}
  for _, raw in ipairs(split_lines(lines)) do
    local line = M.strip_ansi(raw):gsub("\r", ""):gsub("\t", string.rep(" ", TAB_WIDTH))
    if max_width and max_width > 0 and #line > max_width then
      -- Long compiler lines are most useful at their tail.
      line = line:sub(#line - max_width + 1)
    end
    out[#out + 1] = line
  end

  return out
end

local function apply_highlights(lines, offset)
  if not state or not vim.api.nvim_buf_is_valid(state.buf) then
    return
  end

  offset = offset or 0
  local buf = state.buf
  vim.api.nvim_buf_clear_namespace(buf, ns, offset, -1)

  for i, line in ipairs(lines) do
    local lower = line:lower()
    local group
    if lower:find("error:", 1, true) or lower:find("fatal:", 1, true) or lower:find("fail", 1, true) then
      group = "BuildNvimFailure"
    elseif lower:find("warn", 1, true) then
      group = "BuildNvimMuted"
    end

    if group then
      vim.api.nvim_buf_add_highlight(buf, ns, group, offset + i - 1, 0, -1)
    end
  end
end

function M.is_open()
  local current_state = state
  return current_state ~= nil
    and vim.api.nvim_win_is_valid(current_state.win)
    and vim.api.nvim_buf_is_valid(current_state.buf)
end

function M.get_state()
  if not M.is_open() or not state then
    return nil
  end
  return state
end

function M.close()
  if not state then
    return
  end

  if vim.api.nvim_win_is_valid(state.win) then
    vim.api.nvim_win_close(state.win, true)
  end
  state = nil
end

--- Replace every line in the output panel. No-op when the panel is closed.
function M.set_lines(lines, opts)
  if not M.is_open() or not state then
    return
  end

  local formatted = M.format(lines, opts)
  vim.bo[state.buf].modifiable = true
  vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, formatted)
  vim.bo[state.buf].modifiable = false
  apply_highlights(formatted, 0)

  return state
end

--- Append lines to the output panel. No-op when the panel is closed.
function M.append(lines)
  if not M.is_open() or not state then
    return
  end

  local formatted = M.format(lines)
  if #formatted == 0 then
    return state
  end

  local buf = state.buf
  local count = vim.api.nvim_buf_line_count(buf)
  local start = count
  if count == 1 and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == "" then
    start = 0
  end

  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, start, -1, false, formatted)
  vim.bo[buf].modifiable = false
  apply_highlights(formatted, start)

  return state
end

local function dimension(total, ratio, low, high)
  local value = math.floor(total * (tonumber(ratio) or 0.72))
  value = math.max(low, math.min(value, high))
  return math.max(1, math.min(value, total))
end

--- Open (or reuse) the scrollable, scratch output panel.
function M.open(lines, opts)
  opts = opts or {}
  define_highlights()

  if M.is_open() then
    return M.set_lines(lines, opts)
  end
  M.close()

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = false

  local title = opts.title
  if type(title) == "table" then
    title = M.title(title)
  end

  local width = dimension(vim.o.columns, opts.width, 32, 120)
  local height = dimension(vim.o.lines, opts.height, 10, 40)

  local config = {
    relative = "editor",
    row = math.max(0, math.floor((vim.o.lines - height) / 2)),
    col = math.max(0, math.floor((vim.o.columns - width) / 2)),
    width = width,
    height = height,
    style = "minimal",
    border = opts.border or "rounded",
    title = title or " build.nvim: output ",
  }

  local ok, win = pcall(vim.api.nvim_open_win, buf, true, config)
  if not ok then
    -- Some headless setups reject floats; a scratch split is a safe fallback.
    vim.cmd("botright " .. height .. "new")
    win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(win, buf)
  end

  vim.wo[win].winhl = "Normal:NormalFloat,FloatBorder:FloatBorder,FloatTitle:Title"
  vim.wo[win].number = false
  vim.wo[win].relativenumber = false
  vim.wo[win].cursorline = false

  state = { win = win, buf = buf }

  vim.keymap.set("n", "q", M.close, { buffer = buf, nowait = true, silent = true, desc = "Close build output" })
  vim.keymap.set("n", "<Esc>", M.close, { buffer = buf, nowait = true, silent = true, desc = "Close build output" })

  return M.set_lines(lines, opts)
end

--- Build a human-readable window title from a build result.
function M.title(result)
  result = type(result) == "table" and result or {}
  local command = tostring(result.command or "build")

  if result.cancelled then
    return "build.nvim: output (" .. command .. ", cancelled)"
  end

  local code = result.code
  if code == nil and result.ok ~= nil then
    code = result.ok and 0 or 1
  end
  if code ~= nil then
    return "build.nvim: output (" .. command .. ", exit " .. tostring(code) .. ")"
  end

  return "build.nvim: output (" .. command .. ")"
end

return M
