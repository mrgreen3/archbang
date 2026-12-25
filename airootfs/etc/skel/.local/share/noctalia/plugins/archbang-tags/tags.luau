--!nonstrict
-- Mango tags: 1-5 always, 6-9 only when occupied or active.
-- Active tag is a filled square; empty tags are dimmed.
local tags = {}
local started = false

local function draw()
  local nodes = {}
  for i = 1, 9 do
    local t = tags[i] or { active = (i == 1), count = 0 }
    if i <= 5 or t.count > 0 or t.active then
      table.insert(nodes, ui.row({
        key = `tag{i}`,
        minWidth = 22,
        justify = "center",
        align = "center",
        onClick = function() noctalia.runAsync({ "mmsg", "dispatch", `view,{i},0` }) end,
      }, {
        ui.label({
          text = t.active and "\u{F14FB}" or tostring(i),
          color = t.active and "primary" or "on_surface",
          opacity = (t.active or t.count > 0) and 1 or 0.5,
          textAlign = "center",
        }),
      }))
    end
  end
  local container = barWidget.isVertical() and ui.column or ui.row
  barWidget.render(container({ gap = 2, align = "center" }, nodes))
end

local function parse(line)
  local seen = false
  for idx, active, count in string.gmatch(line, '"index":(%d+),"is_active":(%a+),"is_urgent":%a+,"layout":"[^"]*","client_count":(%d+)') do
    tags[tonumber(idx)] = { active = active == "true", count = tonumber(count) }
    seen = true
  end
  if seen then draw() end
end

function update()
  noctalia.setUpdateInterval(60000)
  if not started then
    started = true
    local out = barWidget.outputName() or ""
    draw()
    if out ~= "" then
      noctalia.runAsync({ "mmsg", "get", "tags", out }, function(r) parse(r.stdout or "") end)
      noctalia.runStream(`mmsg watch tags {out}`, parse)
    end
  end
end

function onScroll(axis, steps)
  if axis ~= "vertical" then return end
  noctalia.runAsync({ "mmsg", "dispatch", steps < 0 and "viewtoleft" or "viewtoright" })
end
