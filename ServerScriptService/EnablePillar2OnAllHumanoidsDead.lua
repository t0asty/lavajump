local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local CHECK_TIME = 1 -- check once per second
local DELAY_BEFORE_MOVE = 5
local TARGET_Y = 31.66

-- Check if any player has at least 1 item
local function anyPlayerHasInventory()
	for _, player in ipairs(Players:GetPlayers()) do
		local backpack = player:FindFirstChild("Backpack")
		if backpack and #backpack:GetChildren() > 0 then
			return true
		end
	end
	return false
end

-- Move ALL Pillar2 models in Checkpoint3
local function movePillar2Up()
	local groups = Workspace:FindFirstChild("CheckpointGroups")
	if not groups then return end

	local checkpoint3 = groups:FindFirstChild("Checkpoint3")
	if not checkpoint3 then return end

	for _, obj in ipairs(checkpoint3:GetChildren()) do
		if obj.Name == "Pillar2" and obj:IsA("Model") then
			local pivot = obj:GetPivot().Position
			local newPos = Vector3.new(pivot.X, TARGET_Y, pivot.Z)
			obj:PivotTo(CFrame.new(newPos))
		end
	end
end

-- Run once
task.spawn(function()
	while true do
		task.wait(CHECK_TIME)

		if anyPlayerHasInventory() then
			task.wait(DELAY_BEFORE_MOVE)
			movePillar2Up()
			break
		end
	end
end)
