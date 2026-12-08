--!nonstrict
-- Bar pill "window strip": workspaces + the windows of the focused workspace +
-- the focused window's title, all in ONE pill of a fixed width.
-- Replaces Noctalia's workspaces + taskbar + the old title pill (2026-12-05):
-- those changed width whenever a window opened or closed and pushed the rest
-- of the bar around. Here a new window only rearranges things inside the pill;
-- the pill keeps its width, so nothing else on the bar moves.
--
-- Fed by ~/.local/bin/niri-bar-title (listens to niri):
--   noctalia msg plugin chamalka/gpu-watts:strip all state "<payload>"
--     payload = tab-separated fields:
--       W<idx>[*]           a workspace on this output (* = focused)
--       T<id>[*]:<app_id>   a window on the focused workspace (* = focused)
--       L<glyph>|<title>    the label (window title, or "Workspace N")
--   noctalia msg plugin chamalka/gpu-watts:strip all width <px>
--     whole content width; set by the same helper so the bar has no gaps.

local WIDTH = 320
local workspaces = {}   -- { idx = n, active = bool }
local windows = {}      -- { id = n, app = s, focused = bool }
local glyph = "app-window"
local title = "…"
local iconCache = {}
-- Snap layout button at the left end (2026-12-09): opens the "snap" panel.
-- Its glyph shows the focused workspace's layout, sent by ~/.local/bin/niri-snap:
--   noctalia msg plugin chamalka/gpu-watts:strip all snap <layout|none>
local snapLayout = "none"
local SNAP_GLYPH = {
  halves = "layout-columns", main = "layout-sidebar-right", thirds = "columns-3",
  centre = "layout-distribute-vertical", grid = "layout-grid", sides = "layout-board",
  quarters = "layout-kanban", tabs = "layout-navbar",
}

local DOT = 10          -- inactive workspace dot
local DOT_ACTIVE = 26   -- focused workspace pill
local ICON = 18
local GAP = 6

local function icon(app)
  if iconCache[app] == nil then
    local p = noctalia.appIconPath(app)
    iconCache[app] = (type(p) == "string" and p ~= "") and p or false
  end
  return iconCache[app]
end

local function run(cmd)
  noctalia.runAsync(cmd, function(_) end, 3000)
end

local function clickWs(i)
  local w = workspaces[i]
  if w then run(`niri msg action focus-workspace {w.idx}`) end
end

local function clickWin(i)
  local w = windows[i]
  if w then run(`niri msg action focus-window --id {w.id}`) end
end

-- click handlers are looked up by name (and _G is read-only): one per slot
function onWs1() clickWs(1) end
function onWs2() clickWs(2) end
function onWs3() clickWs(3) end
function onWs4() clickWs(4) end
function onWs5() clickWs(5) end
function onWs6() clickWs(6) end
function onWs7() clickWs(7) end
function onWs8() clickWs(8) end
function onWs9() clickWs(9) end
function onWs10() clickWs(10) end
function onWin1() clickWin(1) end
function onWin2() clickWin(2) end
function onWin3() clickWin(3) end
function onWin4() clickWin(4) end
function onWin5() clickWin(5) end
function onWin6() clickWin(6) end
function onWin7() clickWin(7) end
function onWin8() clickWin(8) end
function onWin9() clickWin(9) end
function onWin10() clickWin(10) end
function onWin11() clickWin(11) end
function onWin12() clickWin(12) end
function onWin13() clickWin(13) end
function onWin14() clickWin(14) end
function onWin15() clickWin(15) end
function onWin16() clickWin(16) end
function onWin17() clickWin(17) end
function onWin18() clickWin(18) end
function onWin19() clickWin(19) end
function onWin20() clickWin(20) end
function onWin21() clickWin(21) end
function onWin22() clickWin(22) end
function onWin23() clickWin(23) end
function onWin24() clickWin(24) end

local function cut(s, chars)
  if chars < 2 then return "" end
  if utf8.len(s) == nil or utf8.len(s) <= chars then return s end
  return string.sub(s, 1, utf8.offset(s, chars) - 1) .. "…"
end

function onSnap()
  noctalia.togglePanel("chamalka/gpu-watts:snap")
end

local function render()
  local kids = {}
  local used = 0
  local sg = SNAP_GLYPH[snapLayout]
  table.insert(kids, ui.row({ width = ICON + 4, height = ICON + 4, align = "center", justify = "center",
    onClick = "onSnap", tooltip = "Snap layouts (Mod+Shift+Space)" }, {
    ui.glyph({ name = sg or "layout-grid-add", size = ICON - 2, color = sg and "primary" or "on_surface_variant" }),
  }))
  used += ICON + 4 + GAP
  for i, w in ipairs(workspaces) do
    if i > 10 then break end
    local wd = w.active and DOT_ACTIVE or DOT
    table.insert(kids, ui.box({
      width = wd, height = DOT, radius = DOT / 2,
      fill = w.active and "primary" or "on_surface_variant",
      opacity = w.active and 1 or 0.45,
      onClick = "onWs" .. i,
    }))
    used += wd + GAP
  end
  if #windows > 0 then
    table.insert(kids, ui.box({ width = 4, height = 1 }))
    used += 4 + GAP
  end
  for i, w in ipairs(windows) do
    if i > 24 then break end
    local p = icon(w.app)
    local node
    if p then
      node = ui.image({ path = p, width = ICON, height = ICON, opacity = w.focused and 1 or 0.55 })
    else
      node = ui.glyph({ name = "app-window", size = ICON - 2, color = w.focused and "primary" or "on_surface_variant" })
    end
    table.insert(kids, ui.row({ width = ICON + 4, height = ICON + 4, align = "center", justify = "center", onClick = "onWin" .. i }, { node }))
    used += ICON + 4 + GAP
  end
  table.insert(kids, ui.box({ width = 6, height = 1 }))
  used += 6 + GAP
  table.insert(kids, ui.glyph({ name = glyph, size = 15, color = "primary" }))
  used += 15 + GAP
  local chars = math.floor((WIDTH - used) / 7.6)
  table.insert(kids, ui.label({ text = cut(title, chars) }))
  barWidget.render(ui.row({ width = WIDTH, gap = GAP, align = "center", flexGrow = 0 }, kids))
end

function onIpc(event, payload)
  if event == "snap" then
    snapLayout = (type(payload) == "string" and payload ~= "") and payload or "none"
    render()
  elseif event == "width" then
    local w = tonumber(payload)
    if w ~= nil then
      WIDTH = math.max(120, math.min(1600, math.floor(w)))
      render()
    end
  elseif event == "state" and type(payload) == "string" then
    local ws, wins = {}, {}
    for field in string.gmatch(payload, "[^\t]+") do
      local kind, rest = string.sub(field, 1, 1), string.sub(field, 2)
      if kind == "W" then
        local n, star = string.match(rest, "^(%d+)(%*?)$")
        if n then table.insert(ws, { idx = tonumber(n), active = star == "*" }) end
      elseif kind == "T" then
        local id, star, app = string.match(rest, "^(%d+)(%*?):(.*)$")
        if id then table.insert(wins, { id = tonumber(id), app = app, focused = star == "*" }) end
      elseif kind == "L" then
        local g, t = string.match(rest, "^([^|]*)|(.*)$")
        if g then
          glyph = (g ~= "" and g) or "app-window"
          title = t
        end
      end
    end
    workspaces, windows = ws, wins
    render()
  end
end

render()
