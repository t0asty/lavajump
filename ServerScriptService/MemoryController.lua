-- Script: ServerScriptService > MemoryController

print("[MEMORY SERVER] MemoryController started")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remoteFolder = ReplicatedStorage:WaitForChild("RemoteEvents")
local reachedCheckpointEvent = remoteFolder:WaitForChild("PlayerReachedCheckpoint")
local showSequenceEvent = remoteFolder:WaitForChild("ShowMemorySequence")

-- Workspace layout:
-- Workspace.CheckpointGroups.Checkpoint1.[Checkpoint1, MemPlat_1..N]
local checkpointGroups = workspace:WaitForChild("CheckpointGroups")
local memoryFolder = checkpointGroups:WaitForChild("Checkpoint1")
local checkpointPart = memoryFolder:WaitForChild("Checkpoint1")

-- Colors used by the game
local COLORS = {
	BrickColor.new("Really red"),
	BrickColor.new("Bright blue"),
	BrickColor.new("New Yeller"),
	BrickColor.new("Lime green"),
}

local COLOR_ROTATE_INTERVAL = 5  -- how fast pads change color
local SEQUENCE_LENGTH = 3

-- Collect all memory platforms
local platforms = {}
for _, p in ipairs(memoryFolder:GetChildren()) do
	if p:IsA("BasePart") and p.Name:match("^MemPlat_") then
		table.insert(platforms, p)
	end
end

if #platforms == 0 then
	warn("MemoryController: No MemPlat_* parts found under Checkpoint1.")
end

-- Give each platform an attribute to store its current color index
for _, plat in ipairs(platforms) do
	plat:SetAttribute("ColorIndex", 1)
end

-- Per-player memory game state
--  playerState[player] = { sequence = {indices}, pos = 1 }
local playerState = {}

-- Teleport player to checkpoint
local function resetToCheckpoint(player)
	local char = player.Character
	if not char then return end

	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp or not checkpointPart then return end

	hrp.CFrame = checkpointPart.CFrame + Vector3.new(0, 3, 0)
end

-- Forever rotate platform colors
task.spawn(function()
	while true do
		for _, plat in ipairs(platforms) do
			local current = plat:GetAttribute("ColorIndex") or 1
			local nextIndex = math.random(1, #COLORS)
			-- ensure it changes
			if nextIndex == current then
				nextIndex = (nextIndex % #COLORS) + 1
			end

			plat:SetAttribute("ColorIndex", nextIndex)
			plat.BrickColor = COLORS[nextIndex]
		end

		task.wait(COLOR_ROTATE_INTERVAL)
	end
end)

-- When a player touches any memory platform, check against their sequence
local function onPlatformTouched(plat, hit)
	local char = hit.Parent
	if not char then return end

	local player = Players:GetPlayerFromCharacter(char)
	if not player then return end

	local state = playerState[player]
	if not state then
		-- player isn't currently in a memory game
		return
	end

	local expectedIndex = state.sequence[state.pos]
	local actualIndex = plat:GetAttribute("ColorIndex")

	if not expectedIndex or not actualIndex then
		return
	end

	print(("SERVER: %s stepped on color index %d, expected %d")
		:format(player.Name, actualIndex, expectedIndex))

	if actualIndex ~= expectedIndex then
		-- WRONG → reset player and clear their state
		print("SERVER: sequence WRONG for", player.Name)
		playerState[player] = nil
		resetToCheckpoint(player)
		return
	end

	-- Correct color
	state.pos += 1

	if state.pos > #state.sequence then
		-- Completed sequence successfully
		print("SERVER: sequence CORRECT for", player.Name)
		playerState[player] = nil
		-- You can add reward logic here if you want
	end
end

-- Connect touch handlers once
for _, plat in ipairs(platforms) do
	plat.Touched:Connect(function(hit)
		onPlatformTouched(plat, hit)
	end)
end

-- When the client says "start memory game" (via MemoryZoneTrigger)
reachedCheckpointEvent.OnServerEvent:Connect(function(player)
	-- Generate a random sequence of color indices
	local seq = {}
	for i = 1, SEQUENCE_LENGTH do
		seq[i] = math.random(1, #COLORS)
	end

	playerState[player] = {
		sequence = seq,
		pos = 1,
	}

	-- Convert indices to color names for the UI
	local colorNames = {}
	for i, idx in ipairs(seq) do
		colorNames[i] = COLORS[idx].Name
	end

	print("SERVER: Starting memory game for", player.Name, "sequence:", table.concat(colorNames, ", "))

	-- Tell the player to show this sequence on screen
	showSequenceEvent:FireClient(player, colorNames)
end)
