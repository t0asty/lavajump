local block = script.Parent
local targetColor = Color3.fromRGB(0, 0, 255) -- the color you want to check for

block.Touched:Connect(function(hit)
	local hum = hit.Parent:FindFirstChild("Humanoid")
	if hum then
		-- Check if the block's color matches the target color
		print(block.Color, targetColor)
		if block.Color == targetColor then
			block.CanCollide = true
		end
	end
end)
