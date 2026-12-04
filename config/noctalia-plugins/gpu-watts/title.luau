--!nonstrict
-- Bar pill: title of the focused window, at a fixed width so the bar keeps
-- its shape. On an empty workspace it shows the workspace instead of
-- disappearing (Noctalia's own active_window widget hides then).
-- Fed by ~/.local/bin/niri-bar-title, which listens to niri and sends
--   noctalia msg plugin chamalka/gpu-watts:title all set "<icon>|<text>"
-- on every focus / title / workspace change (and every 20 s, so a Noctalia
-- restart is caught up quickly).

local WIDTH = 300      -- px, whole pill content
local MAX_CHARS = 38   -- longer titles are cut with "…"
local icon = "app-window"
local text = "…"

local function cut(s)
  if utf8.len(s) == nil or utf8.len(s) <= MAX_CHARS then
    return s
  end
  return string.sub(s, 1, utf8.offset(s, MAX_CHARS) - 1) .. "…"
end

local function render()
  barWidget.render(ui.row({ width = WIDTH, gap = 8, align = "center", flexGrow = 0 }, {
    ui.glyph({ name = icon, size = 15, color = "primary" }),
    ui.label({ text = cut(text) }),
  }))
end

function onIpc(event, payload)
  if event == "set" and type(payload) == "string" then
    local i, t = string.match(payload, "^([^|]*)|(.*)$")
    if i ~= nil then
      icon = (i ~= "" and i) or "app-window"
      text = t
    else
      text = payload
    end
    render()
  end
end

render()
