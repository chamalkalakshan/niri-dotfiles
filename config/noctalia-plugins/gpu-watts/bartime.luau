--!nonstrict
-- The time in the top bar (12-hour, like the built-in clock it replaces), which
-- can step out of the bar: while the big clock hangs under the bar (quickshell
-- config "bar-clock", niri workspace with 0 or 1 windows) that config sends
--   noctalia msg plugin chamalka/gpu-watts:bartime bar pop true
-- and this widget shows nothing; "pop false" brings the time back.
-- bar-clock repeats "pop true" every minute; when that has not come for
-- KEEP seconds (bar-clock stopped or crashed) the time shows itself again.
-- If bar-clock is not running nothing is ever sent and the time just stays.

local KEEP = 130
local popped = false
local heard = 0

local function render()
  if popped then
    barWidget.render(ui.box({ width = 0, height = 0 }))
    return
  end
  barWidget.render(ui.label({ text = os.date("%I:%M %p") }))
end

local function untilNextMinute()
  return (60 - tonumber(os.date("%S"))) * 1000 + 100
end

function onIpc(event, payload)
  if event == "pop" then
    popped = payload == "true"
    heard = os.time()
    render()
  end
end

function update()
  if popped and os.time() - heard > KEEP then
    popped = false
  end
  noctalia.setUpdateInterval(untilNextMinute())
  render()
end

noctalia.setUpdateInterval(untilNextMinute())
render()
