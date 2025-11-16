--[[
	Leaderboard System - Section Time Tracking

	Tracks:
	- Section times: Time between each checkpoint
	- Total Score: Sum of all section times
	- Current Checkpoint: Highest checkpoint reached

	Each section (checkpoint to checkpoint) is timed individually
	Total score = sum of all completed section times
]]

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local CHECKPOINT_TAG = "Checkpoint"
local FINISH_TAG = "Finish"

-- Store player data
local playerData = {}

-- Get checkpoint number from name
local function getCheckpointNumber(checkpointName)
	local number = string.match(checkpointName, "%d+")
	return tonumber(number) or 0
end

-- Count total checkpoints
local function getTotalCheckpoints()
	return #CollectionService:GetTagged(CHECKPOINT_TAG)
end

-- Format time as MM:SS
local function formatTime(seconds)
	local mins = math.floor(seconds / 60)
	local secs = seconds % 60
	return string.format("%02d:%02d", mins, secs)
end

-- Setup leaderboard for a player
local function setupLeaderboard(player)
	-- Create leaderstats folder
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	-- Best Time (personal best - 0 means not completed yet)
	-- This appears first so Roblox sorts by it automatically
	local bestTime = Instance.new("IntValue")
	bestTime.Name = "Best Time"
	bestTime.Value = 0
	bestTime.Parent = leaderstats

	-- Current checkpoint reached
	local checkpoint = Instance.new("IntValue")
	checkpoint.Name = "Checkpoint"
	checkpoint.Value = 0
	checkpoint.Parent = leaderstats

	-- Total score (sum of all section times for current run)
	local totalScore = Instance.new("IntValue")
	totalScore.Name = "Total Score"
	totalScore.Value = 0
	totalScore.Parent = leaderstats

	-- Current section time (time since last checkpoint)
	local sectionTime = Instance.new("IntValue")
	sectionTime.Name = "Section Time"
	sectionTime.Value = 0
	sectionTime.Parent = leaderstats

	-- Store player data
	playerData[player.UserId] = {
		checkpoint = checkpoint,
		totalScore = totalScore,
		sectionTime = sectionTime,
		bestTime = bestTime,
		sectionStartTime = tick(),
		sectionTimes = {}, -- Array of individual section times
		isRunning = true,
		hasFinished = false,
	}

	print("Leaderboard created for " .. player.Name)
end

-- Update checkpoint and calculate section time
local function onCheckpointTouched(checkpoint, hit)
	local character = hit.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	local player = Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end

	local data = playerData[player.UserId]
	if not data then
		return
	end

	local checkpointNum = getCheckpointNumber(checkpoint.Name)

	-- Only update if this is a HIGHER checkpoint (forward progression)
	if checkpointNum > data.checkpoint.Value then
		-- Calculate time for this section
		local sectionElapsed = math.floor(tick() - data.sectionStartTime)

		-- Store section time
		data.sectionTimes[checkpointNum] = sectionElapsed

		-- Add to total score
		data.totalScore.Value = data.totalScore.Value + sectionElapsed

		-- Update checkpoint number
		data.checkpoint.Value = checkpointNum

		-- Reset section timer
		data.sectionStartTime = tick()

		print(
			string.format(
				"%s completed section %d in %s (Total: %s)",
				player.Name,
				checkpointNum,
				formatTime(sectionElapsed),
				formatTime(data.totalScore.Value)
			)
		)
	end
end

-- Handle finishing the course
local function onFinishTouched(finish, hit)
	local character = hit.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	local player = Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end

	local data = playerData[player.UserId]
	if not data or not data.isRunning then
		return
	end

	-- Calculate final section time
	local finalSectionTime = math.floor(tick() - data.sectionStartTime)
	data.totalScore.Value = data.totalScore.Value + finalSectionTime
	local finalTime = data.totalScore.Value

	-- Stop the timer completely
	data.isRunning = false
	data.sectionTime.Value = 0 -- Clear section timer to show completion
	data.hasFinished = true

	-- Update Best Time if this is first completion or faster
	local isNewBest = false
	if data.bestTime.Value == 0 or finalTime < data.bestTime.Value then
		data.bestTime.Value = finalTime
		isNewBest = true
	end

	-- Get player's rank among finishers
	local finishers = {}
	for userId, pData in pairs(playerData) do
		if pData.bestTime.Value > 0 then -- Only count players who finished
			table.insert(finishers, {
				userId = userId,
				player = Players:GetPlayerByUserId(userId),
				time = pData.bestTime.Value,
			})
		end
	end

	-- Sort by best time (fastest first)
	table.sort(finishers, function(a, b)
		return a.time < b.time
	end)

	-- Find player's rank
	local rank = 0
	for i, finisher in ipairs(finishers) do
		if finisher.userId == player.UserId then
			rank = i
			break
		end
	end

	-- Print finish message
	if isNewBest then
		print(
			string.format(
				"🏁 %s FINISHED! Total: %s ⭐ NEW PERSONAL BEST! (Rank: #%d/%d)",
				player.Name,
				formatTime(finalTime),
				rank,
				#finishers
			)
		)
	else
		print(
			string.format(
				"🏁 %s FINISHED! Total: %s (Best: %s, Rank: #%d/%d)",
				player.Name,
				formatTime(finalTime),
				formatTime(data.bestTime.Value),
				rank,
				#finishers
			)
		)
	end

	-- Show section breakdown
	print("  Section times:")
	for i, time in pairs(data.sectionTimes) do
		print(string.format("    Section %d: %s", i, formatTime(time)))
	end
	print(string.format("    Final section: %s", formatTime(finalSectionTime)))

	-- Show top 3 leaderboard
	if #finishers > 0 then
		print("\n  🏆 Top Times:")
		for i = 1, math.min(3, #finishers) do
			local finisher = finishers[i]
			local medal = i == 1 and "🥇" or i == 2 and "🥈" or "🥉"
			print(
				string.format(
					"    %s #%d: %s - %s",
					medal,
					i,
					finisher.player and finisher.player.Name or "Unknown",
					formatTime(finisher.time)
				)
			)
		end
	end
end

-- Reset when player respawns
local function onCharacterAdded(player, character)
	task.wait(0.5)

	local data = playerData[player.UserId]
	if not data then
		return
	end

	-- If player finished, offer option to retry for better time
	if data.hasFinished then
		-- Reset for new run (keep best time)
		data.totalScore.Value = 0
		data.checkpoint.Value = 0
		data.sectionTimes = {}
		data.hasFinished = false
		print(player.Name .. " - Starting new run to beat: " .. formatTime(data.bestTime.Value))
	end

	-- Reset section timer
	data.sectionStartTime = tick()
	data.isRunning = true
end

-- Setup player
local function onPlayerAdded(player)
	setupLeaderboard(player)

	-- Listen for respawns
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)

	-- Handle if character already exists
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

-- Remove player data on leave
local function onPlayerRemoving(player)
	playerData[player.UserId] = nil
end

-- Update section timers every second
task.spawn(function()
	while true do
		task.wait(1)
		for userId, data in pairs(playerData) do
			if data.isRunning then
				local elapsed = math.floor(tick() - data.sectionStartTime)
				data.sectionTime.Value = elapsed
			end
		end
	end
end)

-- Setup checkpoint touch detection
local function setupCheckpoint(checkpoint)
	if not checkpoint:IsA("BasePart") then
		return
	end

	checkpoint.Touched:Connect(function(hit)
		onCheckpointTouched(checkpoint, hit)
	end)
end

-- Setup finish line
local function setupFinish(finish)
	if not finish:IsA("BasePart") then
		return
	end

	finish.Touched:Connect(function(hit)
		onFinishTouched(finish, hit)
	end)

	-- Visual styling
	finish.BrickColor = BrickColor.new("Gold")
	finish.Material = Enum.Material.Neon
	finish.CanCollide = false
	finish.Transparency = 0.3

	print("Finish line ready: " .. finish.Name)
end

-- Initialize checkpoints and finishes
for _, checkpoint in CollectionService:GetTagged(CHECKPOINT_TAG) do
	setupCheckpoint(checkpoint)
end

for _, finish in CollectionService:GetTagged(FINISH_TAG) do
	setupFinish(finish)
end

-- Listen for new tags
CollectionService:GetInstanceAddedSignal(CHECKPOINT_TAG):Connect(setupCheckpoint)
CollectionService:GetInstanceAddedSignal(FINISH_TAG):Connect(setupFinish)

-- Setup players
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

print("✓ Leaderboard system loaded (section time tracking)")
print("Total checkpoints: " .. getTotalCheckpoints())
