--[[
	Checkpoint Respawn System - Forward Progression Only

	- Players can only progress forward through numbered checkpoints
	- Always respawns at highest checkpoint reached
	- Cannot reactivate lower checkpoints
	- Integrates with LeaderboardSystem for time tracking
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CHECKPOINT_TAG = "Checkpoint"

-- Store each player's highest checkpoint
local playerCheckpoints = {}

-- Get checkpoint number from name (e.g., "Checkpoint1" -> 1)
local function getCheckpointNumber(checkpointName)
	local number = string.match(checkpointName, "%d+")
	return tonumber(number) or 0
end

-- When player touches a checkpoint
local function onCheckpointTouched(checkpoint, hit)
	-- Check if it's a player character
	local character = hit.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	-- Get the player
	local player = Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end

	local checkpointNum = getCheckpointNumber(checkpoint.Name)
	local playerData = playerCheckpoints[player.UserId]

	if not playerData then
		-- Initialize player data
		playerCheckpoints[player.UserId] = {
			highestCheckpoint = 0,
			spawnCFrame = checkpoint.CFrame * CFrame.new(0, 5, 0),
		}
		playerData = playerCheckpoints[player.UserId]
	end

	-- Only update if this is a HIGHER checkpoint (forward progression only)
	if checkpointNum > playerData.highestCheckpoint then
		playerData.highestCheckpoint = checkpointNum
		playerData.spawnCFrame = checkpoint.CFrame * CFrame.new(0, 5, 0)

		-- Visual feedback - turn checkpoint green
		checkpoint.BrickColor = BrickColor.new("Lime green")
		checkpoint.Material = Enum.Material.Neon
		checkpoint.Transparency = 0.5

		-- Fire event for LeaderboardSystem to track time
		local event = ReplicatedStorage:FindFirstChild("CheckpointReached")
		if event then
			event:FireAllClients(player, checkpointNum)
		end

		print(
			player.Name
				.. " reached checkpoint "
				.. checkpointNum
				.. " (highest: "
				.. playerData.highestCheckpoint
				.. ")"
		)
	else
		print(
			player.Name
				.. " touched checkpoint "
				.. checkpointNum
				.. " but already at "
				.. playerData.highestCheckpoint
		)
	end
end

-- Setup checkpoint when tagged
local function setupCheckpoint(checkpoint)
	if not checkpoint:IsA("BasePart") then
		warn("Checkpoint must be a Part:", checkpoint:GetFullName())
		return
	end

	-- Make checkpoint non-solid
	checkpoint.CanCollide = false
	checkpoint.Anchored = true

	-- Connect touch event
	checkpoint.Touched:Connect(function(hit)
		onCheckpointTouched(checkpoint, hit)
	end)

	print("Checkpoint ready: " .. checkpoint.Name)
end

-- Respawn player at their highest checkpoint
local function onCharacterAdded(player, character)
	-- Wait for character to load
	local humanoid = character:WaitForChild("Humanoid")
	local rootPart = character:WaitForChild("HumanoidRootPart")

	task.wait(0.1)

	-- Teleport to highest checkpoint reached
	local playerData = playerCheckpoints[player.UserId]
	if playerData and playerData.spawnCFrame then
		rootPart.CFrame = playerData.spawnCFrame
		print(
			player.Name
				.. " respawned at checkpoint "
				.. playerData.highestCheckpoint
		)
	end
end

-- Setup player tracking
local function onPlayerAdded(player)
	-- Listen for respawns
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)

	-- Handle if character already exists
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

-- Clean up player data on leave
local function onPlayerRemoving(player)
	playerCheckpoints[player.UserId] = nil
end

-- Create RemoteEvent for communication with LeaderboardSystem
local event = Instance.new("RemoteEvent")
event.Name = "CheckpointReached"
event.Parent = ReplicatedStorage

-- Initialize: setup all existing checkpoints
for _, checkpoint in CollectionService:GetTagged(CHECKPOINT_TAG) do
	setupCheckpoint(checkpoint)
end

-- Listen for new checkpoints being tagged
CollectionService:GetInstanceAddedSignal(CHECKPOINT_TAG):Connect(setupCheckpoint)

-- Setup all current players
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

-- Setup future players
Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

print("✓ Checkpoint system loaded (forward progression only)")
