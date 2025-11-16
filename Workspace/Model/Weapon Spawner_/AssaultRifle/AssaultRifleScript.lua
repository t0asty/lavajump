--------------------- TEMPLATE ASSAULT RIFLE WEAPON ---------------------------
local function WaitForChild(parent, childName)
	while not parent:FindFirstChild(childName) do parent.ChildAdded:wait() end
	return parent[childName]
end

----- MAGIC NUMBERS ABOUT THE TOOL -----
local Damage = 10
local FireRate = 5 / 30
local Range = 400
local MinSpread = 0.01
local MaxSpread = 0.1
local ClipSize = 30
local SpareAmmo = 600
local AimInaccuracyStepAmount = 0.0125
local ReloadTime = 3
----------------------------------------

local FriendlyReticleColor = Color3.new(0, 1, 0)
local EnemyReticleColor	= Color3.new(1, 0, 0)
local NeutralReticleColor	= Color3.new(1, 1, 1)

local Spread = MinSpread
local AmmoInClip = ClipSize

local Tool = script.Parent
local Handle = WaitForChild(Tool, 'Handle')
local WeaponGui = nil

local LeftButtonDown
local Reloading = false
local IsShooting = false

local MyPlayer, MyCharacter, MyHumanoid, MyMouse
local RecoilAnim, RecoilTrack = nil, nil
local IconURL = Tool.TextureId

local DebrisService = game:GetService('Debris')
local PlayersService = game:GetService('Players')
local FireSound
local FlashHolder = nil
local DecreasedAimLastShot = false
local LastSpreadUpdate = time()

function RayIgnoreCheck(hit, pos)
	if hit then
		if hit.Transparency >= 1 or string.lower(hit.Name) == "water" or
			hit.Name == "Effect" or hit.Name == "Rocket" or
			hit.Name == "Bullet" or hit.Name == "Handle" or
			hit:IsDescendantOf(MyCharacter) then
			return true
		elseif hit:IsA('Terrain') and pos then
			local cellPos = Workspace.Terrain:WorldToCellPreferSolid(pos)
			local cellMat = Workspace.Terrain:GetCell(cellPos.x, cellPos.y, cellPos.z)
			if cellMat == Enum.CellMaterial.Water then return true end
		end
	end
	return false
end

function RayCast(startPos, vec, rayLength)
	local hitObject, hitPos = Workspace:FindPartOnRay(Ray.new(startPos + (vec * 0.01), vec * rayLength), Handle)
	if hitObject and hitPos then
		local distance = rayLength - (hitPos - startPos).magnitude
		if RayIgnoreCheck(hitObject, hitPos) and distance > 0 then
			return RayCast(hitPos, vec, distance)
		end
	end
	return hitObject, hitPos
end

function TagHumanoid(humanoid, player)
	while humanoid:FindFirstChild('creator') do
		humanoid:FindFirstChild('creator'):Destroy()
	end
	local creatorTag = Instance.new("ObjectValue")
	creatorTag.Name = "creator"
	creatorTag.Value = player
	creatorTag.Parent = humanoid
	-- Removed DebrisService:AddItem; tag stays until next hit
	local weaponIconTag = Instance.new("StringValue")
	weaponIconTag.Name = "icon"
	weaponIconTag.Value = IconURL
	weaponIconTag.Parent = creatorTag
end

local function CreateFlash()
	if FlashHolder then
		local flash = Instance.new('Fire', FlashHolder)
		flash.Color = Color3.new(1, 140 / 255, 0)
		flash.SecondaryColor = Color3.new(1, 0, 0)
		flash.Size = 0.3
		DebrisService:AddItem(flash, FireRate / 1.5)
	else
		FlashHolder = Instance.new("Part", Tool)
		FlashHolder.Transparency = 1
		FlashHolder.CanCollide= false
		FlashHolder.Size = Vector3.new(1, 1, 1)
		FlashHolder.Position = Tool.Handle.Position
		local Weld = Instance.new("ManualWeld")
		Weld.C0 = CFrame.new()
		Weld.C1 = CFrame.new(0, 2.2, 0)
		Weld.Part0 = FlashHolder
		Weld.Part1 = Tool.Handle
		Weld.Parent = FlashHolder
	end
end

local function CreateBullet(bulletPos)
	local bullet = Instance.new('Part', Workspace)
	bullet.FormFactor = Enum.FormFactor.Custom
	bullet.Size = Vector3.new(0.1, 0.1, 0.1)
	bullet.BrickColor = MyPlayer.TeamColor
	bullet.Shape = Enum.PartType.Ball
	bullet.CanCollide = false
	bullet.CFrame = CFrame.new(bulletPos)
	bullet.Anchored = true
	bullet.Name = 'Bullet'
	DebrisService:AddItem(bullet, 2.5)
	local fire = Instance.new("Fire", bullet)
	fire.Color = MyPlayer.TeamColor.Color
	fire.SecondaryColor = MyPlayer.TeamColor.Color
	fire.Size = 5
	fire.Heat = 0
	DebrisService:AddItem(fire, 0.2)
	return bullet
end

local function Reload()
	if not Reloading then
		Reloading = true
		if AmmoInClip ~= ClipSize and SpareAmmo > 0 then
			if RecoilTrack then RecoilTrack:Stop() end
			if WeaponGui and WeaponGui.Crosshair:FindFirstChild('ReloadingLabel') then
				WeaponGui.Crosshair.ReloadingLabel.Visible = true
			end
			wait(ReloadTime)
			local ammoToUse = math.min(ClipSize - AmmoInClip, SpareAmmo)
			AmmoInClip = AmmoInClip + ammoToUse
			SpareAmmo = SpareAmmo - ammoToUse
			UpdateAmmo(AmmoInClip)
		end
		Reloading = false
	end
end

function UpdateTargetHit()
	if WeaponGui and WeaponGui.Crosshair:FindFirstChild('TargetHitImage') then
		WeaponGui.Crosshair.TargetHitImage.Visible = true
	end
	wait(0.5)
	if WeaponGui and WeaponGui.Crosshair:FindFirstChild('TargetHitImage') then
		WeaponGui.Crosshair.TargetHitImage.Visible = false
	end
end

function OnFire()
	if IsShooting then return end
	if MyHumanoid and MyHumanoid.Health > 0 then
		if RecoilTrack and AmmoInClip > 0 then RecoilTrack:Play() end
		IsShooting = true
		while LeftButtonDown and AmmoInClip > 0 and not Reloading do
			if Spread and not DecreasedAimLastShot then
				Spread = math.min(MaxSpread, Spread + AimInaccuracyStepAmount)
				UpdateCrosshair(Spread)
			end
			DecreasedAimLastShot = not DecreasedAimLastShot
			if Handle:FindFirstChild('FireSound') then Handle.FireSound:Play() end
			CreateFlash()
			if MyMouse then
				local targetPoint = MyMouse.Hit.p
				local shootDirection = (targetPoint - Handle.Position).unit
				shootDirection = CFrame.Angles(
					(0.5 - math.random()) * 2 * Spread,
					(0.5 - math.random()) * 2 * Spread,
					(0.5 - math.random()) * 2 * Spread
				) * shootDirection

				local hitObject, bulletPos = RayCast(Handle.Position, shootDirection, Range)
				local bullet

				if hitObject then
					bullet = CreateBullet(bulletPos)
					local hitHumanoid = hitObject.Parent:FindFirstChild("Humanoid")
					if hitHumanoid then
						local hitPlayer = PlayersService:GetPlayerFromCharacter(hitHumanoid.Parent)
						if MyPlayer.Neutral or (hitPlayer and hitPlayer.TeamColor ~= MyPlayer.TeamColor) then

							-- Ensure the creator tag is set or updated BEFORE dealing damage
							local creatorTag = hitHumanoid:FindFirstChild("creator")
							if not creatorTag then
								creatorTag = Instance.new("ObjectValue")
								creatorTag.Name = "creator"
								creatorTag.Parent = hitHumanoid
							end
							creatorTag.Value = MyPlayer

							local weaponIconTag = creatorTag:FindFirstChild("icon")
							if not weaponIconTag then
								weaponIconTag = Instance.new("StringValue")
								weaponIconTag.Name = "icon"
								weaponIconTag.Parent = creatorTag
							end
							weaponIconTag.Value = IconURL

							-- Deal damage normally
							hitHumanoid:TakeDamage(Damage)

							if bullet then
								bullet:Destroy()
								bullet = nil
							end

							Spawn(UpdateTargetHit)
						end
					end
				end


				AmmoInClip = AmmoInClip - 1
				UpdateAmmo(AmmoInClip)
			end
			wait(FireRate)
		end
		IsShooting = false
		if AmmoInClip == 0 then Reload() end
		if RecoilTrack then RecoilTrack:Stop() end
	end
end


function UpdateCrosshair(value)
	if WeaponGui then
		local absoluteY = 650
		WeaponGui.Crosshair:TweenSize(
			UDim2.new(0, value * absoluteY * 2 + 23, 0, value * absoluteY * 2 + 23),
			Enum.EasingDirection.Out,
			Enum.EasingStyle.Linear,
			0.33)
	end
end

function UpdateAmmo(value)
	if WeaponGui and WeaponGui.AmmoHud then
		if WeaponGui.AmmoHud:FindFirstChild('ClipAmmo') then
			WeaponGui.AmmoHud.ClipAmmo.Text = AmmoInClip
			if value > 0 and WeaponGui.Crosshair:FindFirstChild('ReloadingLabel') then
				WeaponGui.Crosshair.ReloadingLabel.Visible = false
			end
		end
		if WeaponGui.AmmoHud:FindFirstChild('TotalAmmo') then
			WeaponGui.AmmoHud.TotalAmmo.Text = SpareAmmo
		end
	end
end

function OnMouseDown() LeftButtonDown = true; OnFire() end
function OnMouseUp() LeftButtonDown = false end
function OnKeyDown(key) if string.lower(key) == 'r' then Reload() end end

function OnEquipped(mouse)
	RecoilAnim = WaitForChild(Tool, 'Recoil')
	FireSound  = WaitForChild(Handle, 'FireSound')

	MyCharacter = Tool.Parent
	MyPlayer = PlayersService:GetPlayerFromCharacter(MyCharacter)
	MyHumanoid = MyCharacter:FindFirstChild('Humanoid')
	MyMouse = mouse
	WeaponGui = WaitForChild(Tool, 'WeaponHud'):Clone()
	if WeaponGui and MyPlayer then
		WeaponGui.Parent = MyPlayer.PlayerGui
		UpdateAmmo(AmmoInClip)
	end
	if RecoilAnim then RecoilTrack = MyHumanoid:LoadAnimation(RecoilAnim) end

	if MyMouse then
		MyMouse.Icon = "http://www.roblox.com/asset/?id=18662154"
		MyMouse.Button1Down:connect(OnMouseDown)
		MyMouse.Button1Up:connect(OnMouseUp)
		MyMouse.KeyDown:connect(OnKeyDown)
	end
end

function OnUnequipped()
	LeftButtonDown = false
	Reloading = false
	MyCharacter = nil
	MyHumanoid = nil
	MyPlayer = nil
	MyMouse = nil
	if WeaponGui then WeaponGui.Parent = nil; WeaponGui = nil end
	if RecoilTrack then RecoilTrack:Stop() end
end

local function SetReticleColor(color)
	if WeaponGui and WeaponGui:FindFirstChild('Crosshair') then
		for _, line in pairs(WeaponGui.Crosshair:GetChildren()) do
			if line:IsA('Frame') then line.BorderColor3 = color end
		end
	end
end

Tool.Equipped:connect(OnEquipped)
Tool.Unequipped:connect(OnUnequipped)

while true do
	wait(0.033)
	if WeaponGui and WeaponGui:FindFirstChild('Crosshair') and MyMouse then
		WeaponGui.Crosshair.Position = UDim2.new(0, MyMouse.X, 0, MyMouse.Y)
		SetReticleColor(NeutralReticleColor)
		local target = MyMouse.Target
		if target and target.Parent then
			local player = PlayersService:GetPlayerFromCharacter(target.Parent)
			if player then
				if MyPlayer.Neutral or player.TeamColor ~= MyPlayer.TeamColor then
					SetReticleColor(EnemyReticleColor)
				else
					SetReticleColor(FriendlyReticleColor)
				end
			end
		end
	end
	if Spread and not IsShooting then
		local currTime = time()
		if currTime - LastSpreadUpdate > FireRate * 2 then
			LastSpreadUpdate = currTime
			Spread = math.max(MinSpread, Spread - AimInaccuracyStepAmount)
			UpdateCrosshair(Spread)
		end
	end
end
