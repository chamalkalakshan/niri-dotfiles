--!nonstrict
-- Bar pill: CPU temperature, GPU temperature, GPU power draw.
--   CPU: AMD k10temp "Tctl" (found by name, since hwmon numbers can change).
--   GPU: one nvidia-smi call for temperature + watts.
-- Refreshes every INTERVAL ms.

local INTERVAL = 3000
local cpuPath = nil
local cpuTemp = nil
local gpuTemp = nil
local gpuWatts = nil
local inFlight = false
-- Adaptive pill width: niri-bar-title measures the bar and sends
--   noctalia msg plugin chamalka/gpu-watts:stats all width <px>
-- so this pill fills the space up to the time pill (0 = natural size).
local WIDTH = 176

local function findCpuSensor()
  for i = 0, 15 do
    local base = `/sys/class/hwmon/hwmon{i}`
    local name = noctalia.readFile(base .. "/name")
    if name ~= nil and string.match(name, "^%s*k10temp") then
      return base .. "/temp1_input"
    end
  end
  return nil
end

local function num(v, unit)
  if v == nil then
    return "--" .. unit
  end
  return `{math.floor(v + 0.5)}{unit}`
end

local function item(icon, text)
  return ui.row({ gap = 6, align = "center" }, {
    ui.glyph({ name = icon, size = 15, color = "primary" }),
    ui.label({ text = text }),
  })
end

local function render()
  local opts = { gap = 14, align = "center" }
  if WIDTH > 0 then
    -- fixed width (digits changing must not resize the pill): readings packed left
    opts.width = WIDTH
    opts.justify = "start"
  end
  barWidget.render(ui.row(opts, {
    item("cpu", num(cpuTemp, "°")),
    item("device-gamepad-2", num(gpuTemp, "°")),
    item("bolt", num(gpuWatts, " W")),
  }))
end

local function poll()
  if cpuPath == nil then
    cpuPath = findCpuSensor()
  end
  if cpuPath ~= nil then
    local raw = noctalia.readFile(cpuPath)
    local v = raw and tonumber(string.match(raw, "%d+"))
    cpuTemp = v and v / 1000 or nil
  end
  if inFlight then
    render()
    return
  end
  inFlight = true
  noctalia.runAsync("nvidia-smi --query-gpu=temperature.gpu,power.draw --format=csv,noheader,nounits", function(result)
    inFlight = false
    if type(result) == "table" and result.exitCode == 0 and type(result.stdout) == "string" then
      local t, w = string.match(result.stdout, "([%d%.]+)%s*,%s*([%d%.]+)")
      gpuTemp = tonumber(t)
      gpuWatts = tonumber(w)
    end
    render()
  end, 4000)
end

function onIpc(event, payload)
  if event == "width" then
    local w = tonumber(payload)
    if w ~= nil then
      WIDTH = math.max(0, math.min(1200, math.floor(w)))
      render()
    end
  end
end

function update()
  noctalia.setUpdateInterval(INTERVAL)
  poll()
end

noctalia.setUpdateInterval(INTERVAL)
render()
poll()
