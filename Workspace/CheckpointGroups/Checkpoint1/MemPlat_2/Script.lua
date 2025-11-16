local part = script.Parent

local TOGGLE_TIME = 10
local TRANSPARENT_VALUE = 0.95
local SOLID_VALUE = 0

while true do
	-- Turn OFF (transparent + no collision)
	part.Transparency = TRANSPARENT_VALUE
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false

	task.wait(TOGGLE_TIME)

	-- Turn ON (solid + collision)
	part.Transparency = SOLID_VALUE
	part.CanCollide = true
	part.CanTouch = true
	part.CanQuery = true

	task.wait(TOGGLE_TIME)
end
