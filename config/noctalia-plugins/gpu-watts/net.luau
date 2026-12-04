--!nonstrict
-- Network speed down / up, from /proc/net/dev every INTERVAL ms (all wired and
-- wireless interfaces added together). See cpu.luau for why this replaces
-- Noctalia's own graph.

local INTERVAL = 3000
local down, up = nil, nil
local lastRx, lastTx, lastMs = nil, nil, nil

local function speed(v)
  if v == nil then
    return "--"
  end
  if v >= 1048576 then
    return string.format("%.1f MB/s", v / 1048576)
  end
  return string.format("%.0f kB/s", v / 1024)
end

local function render()
  desktopWidget.render(ui.column({ align = "center", justify = "center" }, {
    ui.row({ gap = 18, align = "center", flexGrow = 0 }, {
      ui.glyph({ name = "arrows-down-up", size = 54, color = "primary" }),
      ui.column({ gap = 2, flexGrow = 0 }, {
        ui.row({ gap = 8, align = "center" }, {
          ui.glyph({ name = "arrow-down", size = 24, color = "primary" }),
          ui.label({ text = speed(down), fontSize = 28, color = "primary" }),
        }),
        ui.row({ gap = 8, align = "center" }, {
          ui.glyph({ name = "arrow-up", size = 24, color = "tertiary" }),
          ui.label({ text = speed(up), fontSize = 28, color = "tertiary" }),
        }),
      }),
    }),
  }))
end

local function take(body)
  if type(body) ~= "string" then
    return
  end
  local rx, tx = 0, 0
  for name, rest in string.gmatch(body, "%s*([%w%-_%.]+):%s*([^\n]+)") do
    if string.match(name, "^en") or string.match(name, "^eth") or string.match(name, "^wl") then
      local n = {}
      for v in string.gmatch(rest, "%d+") do
        table.insert(n, tonumber(v))
      end
      if #n >= 9 then
        rx += n[1]
        tx += n[9]
      end
    end
  end
  local now = noctalia.nowMs()
  if lastMs ~= nil and now > lastMs and rx >= lastRx and tx >= lastTx then
    local seconds = (now - lastMs) / 1000
    down = (rx - lastRx) / seconds
    up = (tx - lastTx) / seconds
  end
  lastRx, lastTx, lastMs = rx, tx, now
  render()
end

local function poll()
  local body = noctalia.readFile("/proc/net/dev")
  if type(body) == "string" and body ~= "" then
    take(body)
  else
    noctalia.runAsync("cat /proc/net/dev", function(result)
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
