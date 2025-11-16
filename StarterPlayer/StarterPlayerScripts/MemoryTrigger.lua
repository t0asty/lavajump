-- LocalScript: StarterPlayer > StarterPlayerScripts > MemoryTrigger
print("[MEMORY CLIENT] MemoryTrigger started")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local mapRoot = workspace:WaitForChild("MapRoot")
local trigger = mapRoot:WaitForChild("MemoryZoneTrigger")

local remoteFolder = ReplicatedStorage:WaitForChild("RemoteEvents")
local reachedCheckpointEvent = remoteFolder:WaitForChild("PlayerReachedCheckpoint")

trigger.Touched:Connect(function(hit)
	local character = player.Character or player.CharacterAdded:Wait()

	if hit and hit:IsDescendantOf(character) then
		print("[MEMORY CLIENT] Firing PlayerReachedCheckpoint")
		reachedCheckpointEvent:FireServer() -- no args!
	end
end)
