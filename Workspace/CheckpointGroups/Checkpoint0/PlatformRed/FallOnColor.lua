local block = script.Parent
local targetColor = Color3.fromRGB(255, 0, 0) -- the color you want to check for

block.Touched:Connect(function(hit)
	local hum = hit.Parent:FindFirstChild("Humanoid")
	if hum then
		-- Check if the block's color matches the target color
		print(block.Color)
		if block.Color == targetColor then
			block.CanCollide = true
		end
	end
end)
