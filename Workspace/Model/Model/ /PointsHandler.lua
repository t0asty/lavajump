-- PointsHandler (for NPC targets)

local humanoid = script.Parent:WaitForChild("Humanoid")

-- Store the last health value
humanoid:SetAttribute("LastHealth", humanoid.MaxHealth)

-- Connect to HealthChanged
humanoid.HealthChanged:Connect(function(newHealth)
	local lastHealth = humanoid:GetAttribute("LastHealth") or humanoid.MaxHealth
	local damage = lastHealth - newHealth
	humanoid:SetAttribute("LastHealth", newHealth)

	if damage > 0 then
		-- Check for creator tag added by the gun
		local creatorTag = humanoid:FindFirstChild("creator")
		if creatorTag and creatorTag.Value then
			local player = creatorTag.Value
			if player and player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Points") then
				-- Award points equal to damage (rounded up)
				player.leaderstats.Points.Value = player.leaderstats.Points.Value + math.ceil(damage)
			end
		end
	end
end)
