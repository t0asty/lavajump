--[[
	Disappearing Platform System - Timed Visibility Challenge

	Platforms fade in/out on a timer, testing player timing and patience.

	Features:
	- Timed disappear/reappear cycles via TweenService
	- Configurable timing, fade speed, and offset
	- Tag parts with "DisappearingPlatform" in CollectionService
	- Visual feedback: transparency changes + CanCollide toggle

	Attributes (set in Studio):
	- OnTime (number): Seconds platform is solid (default: 2)
	- OffTime (number): Seconds platform is gone (default: 2)
	- FadeTime (number): Seconds to fade in/out (default: 0.5)
	- StartOffset (number): Initial delay before cycle (default: 0)
	- StartVisible (boolean): Start solid or invisible (default: true)
]]

local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local PLATFORM_TAG = "DisappearingPlatform"

-- Default timing settings
local DEFAULTS = {
	OnTime = 2,
	OffTime = 2,
	FadeTime = 0.5,
	StartOffset = 0,
	StartVisible = true,
}

-- Create fade tween
local function createFadeTween(platform, targetTransparency, fadeTime)
	local tweenInfo = TweenInfo.new(
		fadeTime,
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.InOut
	)

	return TweenService:Create(platform, tweenInfo, {
		Transparency = targetTransparency,
	})
end

-- Run disappearing cycle for platform
local function runDisappearingCycle(platform, onTime, offTime, fadeTime)
	while platform and platform.Parent do
		-- Visible phase: solid and opaque
		platform.CanCollide = true
		local fadeIn = createFadeTween(platform, 0, fadeTime)
		fadeIn:Play()
		fadeIn.Completed:Wait()

		task.wait(onTime)

		-- Disappear phase: fade out
		local fadeOut = createFadeTween(platform, 1, fadeTime)
		fadeOut:Play()
		fadeOut.Completed:Wait()

		platform.CanCollide = false
		task.wait(offTime)
	end
end

-- Setup a disappearing platform
local function setupPlatform(platform)
	if not platform:IsA("BasePart") then
		warn("DisappearingPlatform must be a Part:", platform:GetFullName())
		return
	end

	-- Ensure platform is anchored
	platform.Anchored = true

	-- Get attributes or use defaults
	local onTime = platform:GetAttribute("OnTime") or DEFAULTS.OnTime
	local offTime = platform:GetAttribute("OffTime") or DEFAULTS.OffTime
	local fadeTime = platform:GetAttribute("FadeTime") or DEFAULTS.FadeTime
	local startOffset = platform:GetAttribute("StartOffset")
		or DEFAULTS.StartOffset
	local startVisible = platform:GetAttribute("StartVisible")
	if startVisible == nil then
		startVisible = DEFAULTS.StartVisible
	end

	-- Set initial state
	if startVisible then
		platform.Transparency = 0
		platform.CanCollide = true
	else
		platform.Transparency = 1
		platform.CanCollide = false
		-- Adjust offset so it appears after OffTime
		startOffset = startOffset + offTime
	end

	-- Start cycle after offset
	task.spawn(function()
		if startOffset > 0 then
			task.wait(startOffset)
		end
		runDisappearingCycle(platform, onTime, offTime, fadeTime)
	end)

	print(
		string.format(
			"✓ Platform '%s' disappearing: On=%ds Off=%ds Fade=%ds",
			platform.Name,
			onTime,
			offTime,
			fadeTime
		)
	)
end

-- Initialize all existing platforms
for _, platform in CollectionService:GetTagged(PLATFORM_TAG) do
	setupPlatform(platform)
end

-- Listen for new platforms being tagged
CollectionService:GetInstanceAddedSignal(PLATFORM_TAG):Connect(setupPlatform)

print("✓ Disappearing Platform System loaded")
print("  Tag parts with '" .. PLATFORM_TAG .. "' to make them fade")
print("  Set Attributes: OnTime, OffTime, FadeTime, StartOffset, StartVisible")
