--!nonstrict
-- One of the three invisible areas around the dropped-down control centre
-- (left of it, right of it, below it). They only exist while the panel that
-- the top edge opened is down. The mouse entering any of them means it has
-- left the panel: close the panel and remove all three again.

local done = false

function onCatch(state)
  if state ~= "true" or done then
    return
  end
  done = true
  noctalia.runAsync("noctalia msg panel-close")
  noctalia.layer.hide("catch-left")
  noctalia.layer.hide("catch-right")
  noctalia.layer.hide("catch-bottom")
end

layer.render(ui.box({ width = 4000, height = 3000, fill = "#00000000", onHover = "onCatch" }))
