local M = {}

local ns = vim.api.nvim_create_namespace("build.nvim")
local state = nil

local function define_highlights()
  vim.api.nvim_set_hl(0, "BuildNvimBody", { default = true, link = "Normal" })
  vim.api.nvim_set_hl(0, "BuildNvimBorder", { default = true, link = "FloatBorder" })
  vim.api.nvim_set_hl(0, "BuildNvimTitle", { default = true, link = "Title" })
  vim.api.nvim_set_hl(0, "BuildNvimStatus", { default = true, fg = "#7aa2f7", bold = true })
  vim.api.nvim_set_hl(0, "BuildNvimSuccess", { default = true, fg = "#9ece6a", bold = true })
  vim.api.nvim_set_hl(0, "BuildNvimFailure", { default = true, fg = "#f7768e", bold = true })
  vim.api.nvim_set_hl(0, "BuildNvimMuted", { default = true, fg = "#6c7086" })
  vim.api.nvim_set_hl(0, "BuildNvimOutput", { default = true, link = "Normal" })
end

local function centered(text, width)
  text = tostring(text)
  if #text >= width then
    return text:sub(1, width)
  end
  return string.rep(" ", math.floor((width - #text) / 2)) .. text
end

local function set_lines(lines)
  if not state or not vim.api.nvim_buf_is_valid(state.buf) then
    return
  end
  vim.bo[state.buf].modifiable = true
  vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, lines)
  vim.bo[state.buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)
end

local function highlight(line, group)
  if state and vim.api.nvim_buf_is_valid(state.buf) and line then
    vim.api.nvim_buf_add_highlight(state.buf, ns, group, line, 0, -1)
  end
end

function M.open(cfg)
  define_highlights()
  M.close()

  local width = math.floor(vim.o.columns * (cfg.width or 0.55))
  local height = math.floor(vim.o.lines * (cfg.height or 0.55))
  width = math.max(32, math.min(width, 100))
  height = math.max(10, math.min(height, 32))

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = false

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = height,
    style = "minimal",
    border = cfg.border or "rounded",
    title = cfg.title or " build.nvim ",
  })

  vim.wo[win].winhl = "Normal:BuildNvimBody,FloatBorder:BuildNvimBorder,FloatTitle:BuildNvimTitle"
  vim.wo[win].cursorline = false

  state = { win = win, buf = buf, width = width, height = height }
  return state
end

function M.update(ctx)
  if not state or not vim.api.nvim_win_is_valid(state.win) then
    return
  end

  local width = vim.api.nvim_win_get_width(state.win)
  local frames = ctx.frames or {}
  local art = frames[ctx.frame] or {}
  local lines = { "" }

  for _, line in ipairs(art) do
    lines[#lines + 1] = centered(line, width)
  end

  lines[#lines + 1] = ""
  lines[#lines + 1] = centered(ctx.spinner .. "  " .. ctx.command, width)
  lines[#lines + 1] = centered(
    string.format("frame %d/%d  |  %.1fs  |  q/<Esc> to cancel", ctx.frame or 0, ctx.total or 0, ctx.elapsed or 0),
    width
  )

  set_lines(lines)
  highlight(#art + 2, "BuildNvimStatus")
  highlight(#art + 3, "BuildNvimMuted")
end

function M.finish(result, cfg)
  if not state or not vim.api.nvim_win_is_valid(state.win) then
    return
  end

  local width = vim.api.nvim_win_get_width(state.win)
  local inner = math.max(8, width - 4)
  local label
  local group

  if result.cancelled then
    label = "[CANCELLED] build stopped after " .. string.format("%.1fs", result.elapsed or 0)
    group = "BuildNvimMuted"
  elseif result.ok then
    label = "[OK] build succeeded in " .. string.format("%.1fs", result.elapsed or 0)
    group = "BuildNvimSuccess"
  else
    label = "[FAIL] build exited with code "
      .. tostring(result.code)
      .. " after "
      .. string.format("%.1fs", result.elapsed or 0)
    group = "BuildNvimFailure"
  end

  local lines = { "", centered(label, width), "" }
  local header_index = 1

  if result.cancelled then
    lines[#lines + 1] = centered("build was cancelled", width)
    lines[#lines + 1] = ""
    lines[#lines + 1] = centered("[q/<Esc>] close", width)
    set_lines(lines)
    highlight(header_index, group)
    highlight(#lines, "BuildNvimMuted")
    return
  end

  local tail = {}
  for _, line in ipairs(result.output or {}) do
    tail[#tail + 1] = line
  end

  local limit = cfg.tail_lines or 12
  if #tail > limit then
    local trimmed = {}
    for i = #tail - limit + 1, #tail do
      trimmed[#trimmed + 1] = tail[i]
    end
    tail = trimmed
  end

  local body = math.max(4, inner - 2)
  local rule = "  +" .. string.rep("-", inner) .. "+"

  local function row(text)
    text = tostring(text):gsub("\r", ""):gsub("\t", "    ")
    if #text > body then
      text = text:sub(#text - body + 1)
    end
    return "  | " .. text .. string.rep(" ", body - #text) .. " |"
  end

  lines[#lines + 1] = rule
  if #tail == 0 then
    lines[#lines + 1] = row(centered("(no output)", body))
  else
    for _, line in ipairs(tail) do
      lines[#lines + 1] = row(line)
    end
  end
  lines[#lines + 1] = rule
  lines[#lines + 1] = ""
  local hint = result.ok and "[q/<Esc>] close" or "[q/<Esc>] close  |  :copen for full output"
  lines[#lines + 1] = centered(hint, width)

  set_lines(lines)
  highlight(header_index, group)
  highlight(#lines - 1, "BuildNvimMuted")
end

function M.get_state()
  return state
end

function M.is_open()
  return state ~= nil and vim.api.nvim_win_is_valid(state.win)
end

function M.close()
  if state then
    if vim.api.nvim_win_is_valid(state.win) then
      vim.api.nvim_win_close(state.win, true)
    end
    state = nil
  end
end

return M
