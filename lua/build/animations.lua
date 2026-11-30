local M = {}

M.scenes = {}

local function load_scene(name)
  local ok, scene = pcall(require, "build.scenes." .. name)
  if ok and type(scene) == "table" and #scene > 0 then
    M.scenes[name] = scene
  end
end

-- Auto-load every module in lua/build/scenes/ so adding art needs no registry
-- edit. New scene files are available immediately as `animation = "<name>"`.
local function load_scene_modules()
  local source = debug.getinfo(1, "S").source:gsub("^@", "")
  local dir = vim.fn.fnamemodify(source, ":p:h") .. "/scenes"
  local files = vim.fn.glob(dir .. "/*.lua", true, true, true)
  table.sort(files)
  for _, path in ipairs(files) do
    local name = path:match("([^\\/]+)%.lua$")
    if name and name ~= "init" then
      load_scene(name)
    end
  end
end

load_scene_modules()

-- A seed sprouts, grows, and blooms.
M.scenes.flower = {
  {
    "                  ",
    "                  ",
    "                  ",
    "                  ",
    "                  ",
    "      ( )         ",
    "  ==============  ",
  },
  {
    "                  ",
    "                  ",
    "                  ",
    "                  ",
    "     \\|/          ",
    "      |           ",
    "  ==============  ",
  },
  {
    "                  ",
    "                  ",
    "     \\|/          ",
    "      |           ",
    "      |           ",
    "      |           ",
    "  ==============  ",
  },
  {
    "                  ",
    "     \\ | /        ",
    "      \\|/         ",
    "      |           ",
    "     / \\          ",
    "      |           ",
    "  ==============  ",
  },
  {
    "     .   .        ",
    "     \\ | /        ",
    "     (   )        ",
    "      \\|/         ",
    "      |           ",
    "     / \\          ",
    "  ==============  ",
  },
  {
    "   \\   |   /      ",
    "  -- \\(*) / --    ",
    "   /   |   \\      ",
    "      |           ",
    "    \\ | /         ",
    "     / \\          ",
    "  ==============  ",
  },
  {
    "  \\    |    /     ",
    " -- \\(***) / --   ",
    "  /    |    \\     ",
    "      |           ",
    "    \\ | /         ",
    "     / \\          ",
    "  ==============  ",
  },
}

-- Two stickmen trade blows until the build finishes.
M.scenes.stickman = {
  {
    "     o          o    ",
    "    /|\\        /|\\   ",
    "    / \\        / \\   ",
    "                     ",
    "                     ",
    "                     ",
    "  ==================  ",
  },
  {
    "    o            o   ",
    "   /|\\--      --/|\\  ",
    "   / \\          / \\  ",
    "                     ",
    "                     ",
    "                     ",
    "  ==================  ",
  },
  {
    "    o    ===>   o    ",
    "   /|\\          /|\\  ",
    "   / \\          / \\  ",
    "                     ",
    "                     ",
    "                     ",
    "  ==================  ",
  },
  {
    "    o     *    \\o/   ",
    "   /|\\       --/|\\   ",
    "   / \\          / \\  ",
    "                     ",
    "                     ",
    "                     ",
    "  ==================  ",
  },
  {
    "    o           o\\   ",
    "   /|\\         -/|\\  ",
    "   / \\          / \\  ",
    "                     ",
    "                     ",
    "                     ",
    "  ==================  ",
  },
  {
    "    o     ^     o    ",
    "   /|\\    |    /|\\   ",
    "   / \\   /|\\   / \\  ",
    "                     ",
    "                     ",
    "                     ",
    "  ==================  ",
  },
}

-- Original "space crawl" scene inspired by Simon Jansen's Star Wars
-- Asciimation: https://www.asciimation.co.nz/
-- The film data itself is not bundled (the site FAQ says it is not distributed).
M.scenes.asciimation = {
  {
    "                                        ",
    "        A LONG TIME AGO...              ",
    "                                        ",
    "     IN A GALAXY FAR, FAR AWAY          ",
    "                                        ",
    "           *    .    *                  ",
    "                                        ",
    "          .  .  .  .                    ",
    "         /   |   \\                      ",
    "    ===<   BUILD   >===                 ",
    "         \\   |   /                      ",
    "       --------------------------       ",
    "                                        ",
  },
  {
    "                                        ",
    "        A LONG TIME AGO...              ",
    "     IN A GALAXY FAR, FAR AWAY          ",
    "                                        ",
    "   .       *         .                  ",
    "                                        ",
    "          .  .  .  .                    ",
    "           /   |   \\                    ",
    "      ===<  BUILD  >===                 ",
    "           \\   |   /                    ",
    "       --------------------------       ",
    "                                        ",
    "                                        ",
  },
  {
    "                                        ",
    "     IN A GALAXY FAR, FAR AWAY          ",
    "                                        ",
    "        IT IS A PERIOD OF CIVIL WAR     ",
    "  *          .          *               ",
    "                                        ",
    "         .  .  .  .                     ",
    "        /   |   \\                       ",
    "   ===<   BUILDING   >===              ",
    "        \\   |   /                       ",
    "       --------------------------       ",
    "                                        ",
    "                                        ",
  },
  {
    "                                        ",
    "        IT IS A PERIOD OF CIVIL WAR     ",
    "                                        ",
    "   REBEL SHIPS ARE COMING...            ",
    "      .          *          .           ",
    "                                        ",
    "       .  .  .  .                       ",
    "      /   |   \\                         ",
    " ===<   BUILD  IN  PROGRESS  >===       ",
    "      \\   |   /                         ",
    "       --------------------------       ",
    "                                        ",
    "                                        ",
  },
  {
    "                                        ",
    "   REBEL SHIPS ARE COMING...            ",
    "                                        ",
    "          THE FORCE IS STRONG           ",
    " *            .             *           ",
    "                                        ",
    "      .  .  .  .                        ",
    "     /   |   \\                          ",
    "===<      ALMOST  THERE      >===       ",
    "     \\   |   /                          ",
    "       --------------------------       ",
    "                                        ",
    "                                        ",
  },
  {
    "                                        ",
    "          THE FORCE IS STRONG           ",
    "                                        ",
    "           MAY THE BUILD BE WITH YOU    ",
    "     .          *          .            ",
    "                                        ",
    "    .  .  .  .                          ",
    "   /   |   \\                            ",
    "===<         SUCCESS        >===        ",
    "   \\   |   /                            ",
    "       --------------------------       ",
    "                                        ",
    "                                        ",
  },
}

local uv = vim.uv or vim.loop
math.randomseed(math.floor(uv.hrtime() % 2147483647))

local function builtin_names()
  local names = {}
  for name, _ in pairs(M.scenes) do
    names[#names + 1] = name
  end
  table.sort(names)
  return names
end

---Pick one of the built-in scenes at random.
function M.random_scene()
  local names = builtin_names()
  if #names == 0 then
    return nil
  end
  return names[math.random(#names)]
end

-- Pad the lines inside every frame to a common width so the popup never jitters.
function M.normalize(scene)
  local width = 0
  for _, frame in ipairs(scene) do
    if type(frame) == "table" then
      for _, line in ipairs(frame) do
        if type(line) == "string" then
          width = math.max(width, #line)
        end
      end
    elseif type(frame) == "string" then
      width = math.max(width, #frame)
    end
  end

  local out = {}
  for _, frame in ipairs(scene) do
    local padded = {}
    if type(frame) == "table" then
      for _, line in ipairs(frame) do
        line = type(line) == "string" and line or ""
        padded[#padded + 1] = line .. string.rep(" ", math.max(0, width - #line))
      end
    else
      local line = type(frame) == "string" and frame or ""
      padded[1] = line .. string.rep(" ", math.max(0, width - #line))
    end
    out[#out + 1] = padded
  end
  return out
end

function M.resolve(scene)
  if scene == nil or scene == false or scene == "none" then
    return nil
  end

  if type(scene) == "function" then
    scene = scene()
  end

  if type(scene) == "string" then
    if scene == "random" then
      scene = M.scenes[M.random_scene()] or M.scenes.flower
    else
      scene = M.scenes[scene] or M.scenes.flower
    end
  end

  if type(scene) ~= "table" or #scene == 0 then
    return nil
  end

  -- A flat list of lines is treated as a single frame.
  if type(scene[1]) == "string" then
    scene = { scene }
  end

  return M.normalize(scene)
end

function M.names()
  local names = builtin_names()
  names[#names + 1] = "random"
  table.sort(names)
  return names
end

return M
