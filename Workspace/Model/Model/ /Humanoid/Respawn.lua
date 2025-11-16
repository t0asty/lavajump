name="Humanoid"

robo=script.Parent:clone()

local function startsWith(str, prefix) 
	return string.sub(string.lower(str), 1, #prefix) == string.lower(prefix)
end

while true do
	wait(10)
	if script.Parent.Humanoid.Health<1 then
		robot=robo:clone()
		robot.Parent=script.Parent.Parent
		robot:makeJoints()
		script.Parent:remove()
		
		-- Find all Part instances in Workspace
		checkpoint0 = Workspace.CheckpointGroups.Checkpoint0
		kids = checkpoint0:GetChildren()
		print(kids)
		for instance in kids do
			if startsWith(kids[instance].Name, "Platform")   then
				kids[instance].CanCollide = false
			end
		end
	end
end
		


