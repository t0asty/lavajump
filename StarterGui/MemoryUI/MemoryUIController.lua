-- LocalScript: StarterGui > MemoryUI > MemoryUIController

print("[MEMORY CLIENT] MemoryUIController started")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remoteFolder = ReplicatedStorage:WaitForChild("RemoteEvents")
local showSequenceEvent = remoteFolder:WaitForChild("ShowMemorySequence")

local gui = script.Parent
local holder = gui:WaitForChild("SequenceHolder")

local steps = {
	holder:WaitForChild("Step1"),
	holder:WaitForChild("Step2"),
	holder:WaitForChild("Step3"),
	holder:WaitForChild("Step4"), -- safe to have a 4th even if SEQUENCE_LENGTH = 3
}

-- Hide everything initially
gui.Enabled = false
for _, frame in ipairs(steps) do
	frame.Visible = false
end

local function showSequence(colorNames)
	-- Debug so we can see what server sent
	print("[MEMORY CLIENT] Showing sequence:", table.concat(colorNames, ", "))

	gui.Enabled = true

	-- Hide all frames first
	for _, frame in ipairs(steps) do
		frame.Visible = false
	end

	-- Show each color as a static box, left to right
	for i = 1, math.min(#steps, #colorNames) do
		local frame = steps[i]
		local colorName = colorNames[i]

		if frame and colorName then
			frame.BackgroundColor3 = BrickColor.new(colorName).Color
			frame.Visible = true
		end
	end

	-- Keep the sequence on screen long enough to be readable
	task.wait(6)  -- <- change this to 8/10 if you want longer

	-- Hide again
	for _, frame in ipairs(steps) do
		frame.Visible = false
	end
	gui.Enabled = false
end

showSequenceEvent.OnClientEvent:Connect(showSequence)
