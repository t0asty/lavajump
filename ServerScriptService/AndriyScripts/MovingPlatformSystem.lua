--[[
	Moving Platform System - Physics-Based Obstacles

	Creates moving platforms that players must navigate to progress.

	Features:
	- Horizontal & vertical movement via TweenService
	- Configurable via Attributes: Distance, Speed, Axis
	- Tag parts with "MovingPlatform" in CollectionService
	- Anchored parts for predictable physics
	- Ping-pong style back-and-forth movement

	Attributes (set in Studio):
	- Distance (number): How far to move (studs, default: 10)
	- Speed (number): Movement speed (studs/sec, default: 5)
	- Axis (string): "X", "Y", or "Z" (default: "X")
	- Delay (number): Initial delay before moving (default: 0)
]]

local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local PLATFORM_TAG = "MovingPlatform"

-- Default movement settings
local DEFAULTS = {
	Distance = 10,
	Speed = 5,
	Axis = "X",
	Delay = 0,
}

-- Create tween for platform movement
local function createMovementTween(platform, startCFrame, endCFrame, speed)
	local distance = (endCFrame.Position - startCFrame.Position).Magnitude
	local duration = distance / speed

	local tweenInfo = TweenInfo.new(
		duration,
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.InOut,
		-1, -- Infinite repeats
		true, -- Reverses (ping-pong)
		0 -- No delay between cycles
	)

	local tween = TweenService:Create(
		platform,
		tweenInfo,
		{ CFrame = endCFrame }
	)

	return tween
end

-- Get axis vector from attribute
local function getAxisVector(axisName)
	if axisName == "X" then
		return Vector3.new(1, 0, 0)
	elseif axisName == "Y" then
		return Vector3.new(0, 1, 0)
	elseif axisName == "Z" then
		return Vector3.new(0, 0, 1)
	else
		warn("Invalid axis: " .. tostring(axisName) .. ", using X")
		return Vector3.new(1, 0, 0)
	end
end

-- Setup a moving platform
local function setupPlatform(platform)
	if not platform:IsA("BasePart") then
		warn("MovingPlatform must be a Part:", platform:GetFullName())
		return
	end

	-- Ensure platform is anchored
	platform.Anchored = true

	-- Get attributes or use defaults
	local distance = platform:GetAttribute("Distance") or DEFAULTS.Distance
	local speed = platform:GetAttribute("Speed") or DEFAULTS.Speed
	local axisName = platform:GetAttribute("Axis") or DEFAULTS.Axis
	local delay = platform:GetAttribute("Delay") or DEFAULTS.Delay

	-- Calculate movement
	local startCFrame = platform.CFrame
	local axisVector = getAxisVector(axisName)
	local endCFrame = startCFrame + (axisVector * distance)

	-- Create and start tween after delay
	task.wait(delay)

	local tween = createMovementTween(platform, startCFrame, endCFrame, speed)
	tween:Play()

	print(
		string.format(
			"✓ Platform '%s' moving on %s axis: %d studs @ %d s/s",
			platform.Name,
			axisName,
			distance,
			speed
		)
	)
end

-- Initialize all existing platforms
for _, platform in CollectionService:GetTagged(PLATFORM_TAG) do
	task.spawn(function()
		setupPlatform(platform)
	end)
end

-- Listen for new platforms being tagged
CollectionService:GetInstanceAddedSignal(PLATFORM_TAG):Connect(function(
	platform
)
	task.spawn(function()
		setupPlatform(platform)
	end)
end)

print("✓ Moving Platform System loaded")
print("  Tag parts with '" .. PLATFORM_TAG .. "' to make them move")
print("  Set Attributes: Distance, Speed, Axis (X/Y/Z), Delay")
