--!nonstrict
-- Snap layouts panel (2026-12-09), like Windows 11's Snap Layouts.
-- Opened by the layout button at the left of the window strip (strip.luau) or
-- Mod+Shift+Space (noctalia msg panel-toggle chamalka/gpu-watts:snap).
--   click a zone        -> the focused window goes there, the others fill the rest
--   click a tile's frame or name -> all windows arranged, the focused one is the main one
--   hover               -> live preview: the windows really move; leaving / closing undoes it
--   mouse out of the dropdown for LEAVE_MS -> it closes and the windows go back
--   Auto switch         -> re-arrange when windows open / close (remembered per workspace)
-- The work is done by ~/.local/bin/niri-snap; the layouts here must match its LAYOUTS
-- (same ids, same columns, zones numbered left->right, top->bottom).

local LAYOUTS = {
  { id = "halves",   name = "Halves",       cols = { { 50, 1 }, { 50, 1 } } },
  { id = "main",     name = "Main + stack", cols = { { 66.667, 1 }, { 33.333, 2 } } },
  { id = "thirds",   name = "Thirds",       cols = { { 33.333, 1 }, { 33.333, 1 }, { 33.333, 1 } } },
  { id = "centre",   name = "Wide centre",  cols = { { 25, 1 }, { 50, 1 }, { 25, 1 } } },
  { id = "grid",     name = "Grid",         cols = { { 50, 2 }, { 50, 2 } } },
  { id = "sides",    name = "Main + sides", cols = { { 25, 2 }, { 50, 1 }, { 25, 2 } } },
  { id = "quarters", name = "Quarters",     cols = { { 25, 1 }, { 25, 1 }, { 25, 1 }, { 25, 1 } } },
  { id = "tabs",     name = "Tabs",         cols = { { 100, 1 } } },
}
local PER_ROW = 4
local TW, TH = 132, 58        -- thumbnail (about the ultrawide's 21:9)
local PAD, GAP = 4, 3

local current = ""
local auto = false
local windows = -1
local hovered = nil           -- "layout:zone" or "layout:frame"
local SNAP = noctalia.expandPath("~/.local/bin/niri-snap")

-- Live preview: hovering a zone / frame arranges the windows for real after a
-- short pause (HOVER_MS, so sweeping across the panel doesn't shuffle them);
-- leaving the layouts or closing the panel without a click puts them back.
local HOVER_MS = 150
local busy = false        -- a niri-snap preview/revert is running
local applied = nil       -- what is on screen now: a hover key, or nil = the original
local committed = false   -- a layout was clicked
local token = 0

local function previewArgs(key)
  local id, z = string.match(key, "^([%w]+):(%w+)$")
  if not id then return nil end
  if z == "frame" then return { SNAP, "preview", id } end
  return { SNAP, "preview", id, "--zone", z }
end

local function pump()
  if busy or committed then return end
  local want = hovered
  if want == applied then return end
  local args = want and previewArgs(want) or { SNAP, "revert" }
  if not args then return end
  busy = true
  noctalia.runAsync(args, function(_)
    busy = false
    applied = want
    pump()               -- the mouse may have moved on meanwhile
  end, 15000)
end

local function schedule()
  token += 1
  local mine = token
  noctalia.runAsync({ "sleep", tostring(HOVER_MS / 1000) }, function(_)
    if mine == token then pump() end
  end, 3000)
end

local function snap(args)
  committed = true
  token += 1
  panel.close()
  noctalia.runAsync(args, function(_) end, 15000)
end

-- Mouse leaving the dropdown: once the mouse has been inside, LEAVE_MS outside
-- closes it (and onClose puts the windows back), like Windows' snap flyout.
-- Inside = any element of the panel is hovered (the whole panel is wrapped in a
-- hover area, so the gaps between thumbnails count as inside). Tracked as a set:
-- the order of enter/leave events between nested elements does not matter.
local LEAVE_MS = 500
local inside = {}         -- hovered element keys
local everInside = false
local leaveToken = 0

local function anyInside()
  for _ in pairs(inside) do return true end
  return false
end

local function trackInside(state, key)
  key = (key ~= nil and key ~= "") and key or "?"
  if state == "true" then
    inside[key] = true
    everInside = true
    leaveToken += 1
    return
  end
  inside[key] = nil
  if anyInside() or not everInside then return end
  leaveToken += 1
  local mine = leaveToken
  noctalia.runAsync({ "sleep", tostring(LEAVE_MS / 1000) }, function(_)
    if mine == leaveToken and not anyInside() and not committed then
      panel.close()
    end
  end, 3000)
end

function onPanelHover(state, key)
  trackInside(state, key)
end

function onZoneHover(state, key)
  trackInside(state, key)
  if state == "true" then
    hovered = key
  elseif hovered == key then
    hovered = nil
  end
  render()
  schedule()
end

local function thumb(L)
  local inner = TW - 2 * PAD - GAP * (#L.cols - 1)
  local colsUi = {}
  local zone = 0
  for _, c in ipairs(L.cols) do
    local w = math.floor(inner * c[1] / 100 + 0.5)
    local rows = c[2]
    local h = math.floor((TH - 2 * PAD - GAP * (rows - 1)) / rows)
    local cells = {}
    for _r = 1, rows do
      zone += 1
      local z = zone
      local key = L.id .. ":" .. z
      local hot = hovered == key
      table.insert(cells, ui.box({
        key = key, width = w, height = h, radius = 4,
        fill = hot and "primary" or (L.id == current and "primary/0.45" or "primary/0.22"),
        onHover = "onZoneHover",
        onClick = function() snap({ SNAP, "apply", L.id, "--zone", tostring(z) }) end,
      }))
    end
    table.insert(colsUi, ui.column({ gap = GAP, width = w }, cells))
  end
  local frameHot = hovered == L.id .. ":frame"
  return ui.column({ gap = 5, align = "center" }, {
    ui.row({
      key = L.id .. ":frame",
      width = TW, height = TH, padding = PAD, gap = GAP, radius = 8,
      fill = "surface_container_high",
      border = (L.id == current or frameHot) and "primary" or "outline_variant",
      borderWidth = (L.id == current) and 2 or 1,
      onHover = "onZoneHover",
      onClick = function() snap({ SNAP, "apply", L.id }) end,
      tooltip = "Arrange all windows: " .. L.name,
    }, colsUi),
    ui.row({ onClick = function() snap({ SNAP, "apply", L.id }) end }, {
      ui.label({ text = L.name, fontSize = 11, color = (L.id == current) and "primary" or "on_surface_variant" }),
    }),
  })
end

function onAuto(value)
  auto = value == "true"
  noctalia.runAsync({ SNAP, "auto", auto and "on" or "off" }, function(_) end, 3000)
  render()
end

function render()
  local rows = {}
  local row = {}
  for i, L in ipairs(LAYOUTS) do
    table.insert(row, thumb(L))
    if #row == PER_ROW or i == #LAYOUTS then
      table.insert(rows, ui.row({ gap = 14, justify = "start" }, row))
      row = {}
    end
  end
  local hint = "Click a zone for the focused window, or a frame to arrange them all"
  if windows == 0 then
    hint = "No tiled windows on this workspace"
  elseif windows == 1 then
    hint = "Only one tiled window here; open another to arrange"
  end
  panel.render(ui.column({ gap = 12, key = "panel", onHover = "onPanelHover", flexGrow = 1 }, {
    ui.row({ align = "center", gap = 8 }, {
      ui.glyph({ name = "layout-board-split", size = 18, color = "primary" }),
      ui.label({ text = "Snap layouts", fontSize = 15, fontWeight = "bold", color = "primary", flexGrow = 1 }),
      ui.label({ text = "Auto", fontSize = 12, color = "on_surface_variant" }),
      ui.toggle({ checked = auto, onChange = "onAuto" }),
    }),
    ui.column({ gap = 12 }, rows),
    ui.label({ text = hint, fontSize = 11, color = "on_surface_variant" }),
  }))
end

function onClose()
  token += 1
  hovered = nil
  if not committed then
    -- runs after any preview still going (niri-snap takes a lock)
    noctalia.runAsync({ SNAP, "revert" }, function(_) end, 15000)
  end
  applied = nil
end

function onOpen(_context)
  hovered = nil
  applied = nil
  committed = false
  busy = false
  inside = {}
  everInside = false
  leaveToken += 1
  render()
  noctalia.runAsync({ SNAP, "status" }, function(result)
    if result and result.exitCode == 0 then
      local ok, st = pcall(noctalia.json.decode, result.stdout)
      if ok and type(st) == "table" then
        current = st.layout or ""
        auto = st.auto == true
        windows = tonumber(st.windows) or -1
        render()
      end
    end
  end, 3000)
end

render()
