--!nonstrict
-- Memory in use (percent of RAM that is not "available"), from /proc/meminfo
-- every INTERVAL ms. See cpu.luau for why this replaces Noctalia's own gauge.

local INTERVAL = 5000
local percent = nil

local function render()
  local text = percent ~= nil and `{math.floor(percent + 0.5)}%` or "--%"
  local share = percent ~= nil and math.clamp(percent / 100, 0, 1) or 0
  desktopWidget.render(ui.column({ align = "center", justify = "center" }, {
    ui.row({ gap = 14, align = "center", flexGrow = 0 }, {
      ui.glyph({ name = "stack-2", size = 54, color = "primary" }),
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
  local total = tonumber(string.match(body, "MemTotal:%s+(%d+)"))
  local avail = tonumber(string.match(body, "MemAvailable:%s+(%d+)"))
  if total ~= nil and avail ~= nil and total > 0 then
    percent = 100 * (total - avail) / total
  end
  render()
end

local function poll()
  local body = noctalia.readFile("/proc/meminfo")
  if type(body) == "string" and body ~= "" then
    take(body)
  else
    noctalia.runAsync("head -3 /proc/meminfo", function(result)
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
