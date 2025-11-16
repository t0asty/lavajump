local Workspace = game:GetService("Workspace")

-- Define 5 predefined colors
colors = {
    Color3.fromRGB(255, 0, 0),    -- Red
    Color3.fromRGB(0, 255, 0),    -- Green
    Color3.fromRGB(0, 0, 255),    -- Blue
    Color3.fromRGB(255, 255, 0),  -- Yellow
    Color3.fromRGB(255, 0, 255),  -- Magenta
}

local function startsWith(str, prefix) 
	return string.sub(string.lower(str), 1, #prefix) == string.lower(prefix)
end

local colorIndex = 1
while true do
	-- Find all Part instances in Workspace
	checkpoint0 = Workspace.CheckpointGroups.Checkpoint0
	kids = checkpoint0:GetChildren()
	for instance in kids do
        if startsWith(kids[instance].Name, "Platform") and not kids[instance].CanCollide  then
			kids[instance].Color = colors[(colorIndex+instance) % #colors + 1]
        end
    end

    -- Move to next color
    colorIndex = colorIndex + 1
    if colorIndex > #colors then
        colorIndex = 1
    end
    task.wait(2)
end

