local player = game.Players.LocalPlayer
local pointsLabel = script.Parent:WaitForChild("PointsLabel")

-- Function to update the label
local function updatePoints()
	local points = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Points")
	if points then
		pointsLabel.Text = "Points: " .. points.Value
	end
end

-- Connect the function to Points changing
local points = player:WaitForChild("leaderstats"):WaitForChild("Points")
points.Changed:Connect(updatePoints)

-- Initialize label
updatePoints()
