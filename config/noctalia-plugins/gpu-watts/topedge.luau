--!nonstrict
-- An invisible strip on the top edge of the screen, in the middle. Pushing the
-- mouse up into it drops the control centre down (like Caelestia's dashboard).
-- It then puts three invisible "catchers" around the panel (catch.luau): when
-- the mouse leaves the panel and enters one of them, the panel goes back up.
-- Sizes and places are in plugin.toml; WAIT_MS keeps a pointer that only
-- brushes the edge from opening it.

local WAIT_MS = 120
local PANEL = "noctalia msg panel-open control-center home"
local inside = false
local token = 0

function onEdge(state)
  inside = state == "true"
  token += 1
  if not inside then
    return
  end
  local mine = token
  noctalia.runAsync(`sleep {WAIT_MS / 1000}`, function()
    if inside and mine == token then
      noctalia.runAsync(PANEL, function()
        noctalia.layer.show("catch-left")
        noctalia.layer.show("catch-right")
        noctalia.layer.show("catch-bottom")
      end, 3000)
    end
  end, 2000)
end

layer.render(ui.box({ width = 520, height = 4, fill = "#00000000", onHover = "onEdge" }))
