--!nonstrict
-- GPU power draw in watts, laid out like Noctalia's own gauge tiles:
-- icon, small level bar (share of the card's power limit), big number.
-- Asks nvidia-smi every INTERVAL ms; one short process each time.

local INTERVAL = 3000
local watts = nil
local limit = 250
local inFlight = false

local function render()
  local text = "-- W"
  local share = 0
  if watts ~= nil then
    text = `{math.floor(watts + 0.5)} W`
    share = math.clamp(watts / limit, 0, 1)
  end
  desktopWidget.render(ui.column({ align = "center", justify = "center" }, {
    ui.row({ gap = 14, align = "center", flexGrow = 0 }, {
      ui.glyph({ name = "bolt", size = 54, color = "primary" }),
      ui.row({ width = 64, height = 10, radius = 5, fill = "primary/0.2", flexGrow = 0 }, {
        ui.box({ width = math.max(64 * share, 2), height = 10, radius = 5, fill = "primary" }),
      }),
      ui.label({ text = text, fontSize = 50, color = "primary", flexGrow = 0 }),
    }),
  }))
end

local function poll()
  if inFlight then
    return
  end
  inFlight = true
  noctalia.runAsync("nvidia-smi --query-gpu=power.draw,power.limit --format=csv,noheader,nounits", function(result)
    inFlight = false
    if type(result) == "table" and result.exitCode == 0 and type(result.stdout) == "string" then
      local a, b = string.match(result.stdout, "([%d%.]+)%s*,%s*([%d%.]+)")
      if a ~= nil then
        watts = tonumber(a)
        limit = tonumber(b) or limit
      end
    end
    render()
  end, 4000)
end

function update()
  noctalia.setUpdateInterval(INTERVAL)
  poll()
end

render()
poll()
