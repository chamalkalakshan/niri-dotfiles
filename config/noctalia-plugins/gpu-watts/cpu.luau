--!nonstrict
-- CPU use in percent, read from /proc/stat every INTERVAL ms.
-- Replaces Noctalia's own gauge on the lock screen, which redraws the whole
-- lock screen 100 times a second (measured 2026-12-03); this one only redraws
-- when the number is refreshed.

local INTERVAL = 3000
local percent = nil
local lastIdle, lastTotal = nil, nil

local function render()
  local text = percent ~= nil and `{math.floor(percent + 0.5)}%` or "--%"
  local share = percent ~= nil and math.clamp(percent / 100, 0, 1) or 0
  desktopWidget.render(ui.column({ align = "center", justify = "center" }, {
    ui.row({ gap = 14, align = "center", flexGrow = 0 }, {
      ui.glyph({ name = "cpu", size = 54, color = "primary" }),
      ui.row({ width = 64, height = 10, radius = 5, fill = "primary/0.2", flexGrow = 0 }, {
        ui.box({ width = math.max(64 * share, 2), height = 10, radius = 5, fill = "primary" }),
      }),
      ui.label({ text = text, fontSize = 50, color = "primary", flexGrow = 0 }),
    }),
  }))
end

local function take(body)
  if type(body) ~= "string" then
    return
  end
  local line = string.match(body, "cpu%s+([^\n]+)")
  if line == nil then
    return
  end
  local n = {}
  for v in string.gmatch(line, "%d+") do
    table.insert(n, tonumber(v))
  end
  if #n < 5 then
    return
  end
  local total = 0
  for i = 1, math.min(#n, 8) do
    total += n[i]
  end
  local idle = n[4] + n[5]
  if lastTotal ~= nil and total > lastTotal then
    percent = 100 * (1 - (idle - lastIdle) / (total - lastTotal))
  end
  lastIdle, lastTotal = idle, total
  render()
end

local function poll()
  local body = noctalia.readFile("/proc/stat")
  if type(body) == "string" and body ~= "" then
    take(body)
  else
    noctalia.runAsync("head -1 /proc/stat", function(result)
      if type(result) == "table" then
        take(result.stdout)
      end
    end, 2000)
  end
end

function update()
  noctalia.setUpdateInterval(INTERVAL)
  poll()
end

render()
poll()
