local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local tool = script.Parent
local shootEvent = ReplicatedStorage:WaitForChild("ShootEvent")
local camera = workspace.CurrentCamera

-- ================= ТВОИ ИСХОДНЫЕ ID АНИМАЦИЙ =================
local ANIM_ID_EQUIP   = "rbxassetid://114962339699165" 
local ANIM_ID_AIMING  = "rbxassetid://130099545379792" 
local ANIM_ID_RELOAD  = "rbxassetid://131473008212827" 
local ANIM_ID_SHOOT   = "rbxassetid://101921162089076"  

-- ================= ТВОИ ТОЧНЫЕ ID ДЛЯ ПЕРЕКАТОВ =================
local ANIM_ID_ROLL_FORWARD = "rbxassetid://92974518169672" 
local ANIM_ID_ROLL_BACK    = "rbxassetid://92974518169672" 
local ANIM_ID_ROLL_LEFT    = "rbxassetid://86340701951763" 
local ANIM_ID_ROLL_RIGHT   = "rbxassetid://136306010141088" 
-- ===================================================================

local FIRE_RATE = 0.1 
local WEAPON_NAME = "Carabine" 
local MAX_AMMO = 20
local currentAmmo = MAX_AMMO

-- Настройки перекатов
local ROLL_COOLDOWN = 2.0   
local ROLL_SPEED = 14       
local ROLL_DURATION = 1.5   

-- Смещение визуального прицела чуть ниже центра (строго -25 пикселей)
local CROSSHAIR_Y_DISPLAY_OFFSET = -25 

local Tracks = {}
local connections = {}
local isAiming = false
local isReloading = false
local isEquipped = false
local isShooting = false 
local isRolling = false   
local lastRollTime = 0    

local crosshairObj = nil
local patroniFrame = nil
local patroniLabel = nil
local gunnameLabel = nil

-- [БРОНЕБОЙНАЯ АВТО-ГЕНЕРАЦИЯ]: Если прицел пропал, этот метод мгновенно создаст его заново
local function verifyAndCreateCrosshair()
	local crosshairGui = playerGui:FindFirstChild("SeaProject_SimpleCrosshairGui")
	if not crosshairGui then
		crosshairGui = Instance.new("ScreenGui")
		crosshairGui.Name = "SeaProject_SimpleCrosshairGui"
		crosshairGui.ResetOnSpawn = false
		crosshairGui.Parent = playerGui
	end

	crosshairObj = crosshairGui:FindFirstChild("CrosshairCore")
	if not crosshairObj then
		crosshairObj = Instance.new("Frame")
		crosshairObj.Name = "CrosshairCore"
		crosshairObj.AnchorPoint = Vector2.new(0.5, 0.5)
		crosshairObj.Size = UDim2.new(0, 32, 0, 32)
		crosshairObj.Position = UDim2.new(0.5, 0, 0.5, CROSSHAIR_Y_DISPLAY_OFFSET) 
		crosshairObj.BackgroundTransparency = 1
		crosshairObj.Visible = false
		crosshairObj.Parent = crosshairGui

		local function createLine(name, size, pos)
			local line = Instance.new("Frame")
			line.Name = name
			line.Size = size
			line.Position = pos
			line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			line.BorderSizePixel = 0
			line.Parent = crosshairObj
		end
		createLine("Top", UDim2.new(0, 2, 0, 8), UDim2.new(0.5, -1, 0, 2))
		createLine("Bottom", UDim2.new(0, 2, 0, 8), UDim2.new(0.5, -1, 1, -10))
		createLine("Left", UDim2.new(0, 8, 0, 2), UDim2.new(0, 2, 0.5, -1))
		createLine("Right", UDim2.new(0, 8, 0, 2), UDim2.new(1, -10, 0.5, -1))
	end
end

-- ФУНКЦИЯ СИНХРОНИЗАЦИИ БОЕВОГО СОСТОЯНИЯ (РАБОТАЕТ НА ЛКМ И ПКМ)
local function syncCombatState(humanoid)
	if not isEquipped then return end
	verifyAndCreateCrosshair() -- Защита от случайного удаления перед включением видимости

	if (isAiming or isShooting) and not isReloading and not isRolling then
		if crosshairObj then crosshairObj.Visible = true end

		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		humanoid.AutoRotate = false 
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) 

		TweenService:Create(humanoid, TweenInfo.new(0.15), {CameraOffset = Vector3.new(2, 0.4, 0)}):Play()
		TweenService:Create(camera, TweenInfo.new(0.15), {FieldOfView = isAiming and 45 or 70}):Play()

		if Tracks.Equip and Tracks.Equip.IsPlaying then Tracks.Equip:Stop(0.1) end
		if Tracks.Aiming and not Tracks.Aiming.IsPlaying then Tracks.Aiming:Play(0.1) end
	else
		if crosshairObj then crosshairObj.Visible = false end
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		humanoid.AutoRotate = true 
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true) 

		TweenService:Create(humanoid, TweenInfo.new(0.15), {CameraOffset = Vector3.new(0, 0, 0)}):Play()
		TweenService:Create(camera, TweenInfo.new(0.15), {FieldOfView = 70}):Play()

		if Tracks.Aiming and Tracks.Aiming.IsPlaying then Tracks.Aiming:Stop(0.1) end
		if Tracks.Equip and not Tracks.Equip.IsPlaying and not isReloading and not isRolling then 
			Tracks.Equip:Play(0.1) 
		end
	end
end

local function updateAmmoHUD()
	if patroniLabel and gunnameLabel then
		gunnameLabel.Text = WEAPON_NAME
		patroniLabel.Text = tostring(currentAmmo) .. " / " .. tostring(MAX_AMMO)
	end
end

local function performDirectionalRoll(humanoid, rootPart)
	local currentTime = os.clock()
	if currentTime - lastRollTime < ROLL_COOLDOWN or humanoid.FloorMaterial == Enum.Material.Air then return end
	lastRollTime = currentTime

	isRolling = true
	verifyAndCreateCrosshair()
	if crosshairObj then crosshairObj.Visible = false end

	local rollVector = rootPart.CFrame.LookVector
	local selectedRollTrack = Tracks.RollForward 

	local isW = UserInputService:IsKeyDown(Enum.KeyCode.W)
	local isS = UserInputService:IsKeyDown(Enum.KeyCode.S)
	local isA = UserInputService:IsKeyDown(Enum.KeyCode.A)
	local isD = UserInputService:IsKeyDown(Enum.KeyCode.D)

	if isW then rollVector = rootPart.CFrame.LookVector selectedRollTrack = Tracks.RollForward
	elseif isS then rollVector = -rootPart.CFrame.LookVector selectedRollTrack = Tracks.RollBack
	elseif isA then rollVector = -rootPart.CFrame.RightVector selectedRollTrack = Tracks.RollLeft
	elseif isD then rollVector = rootPart.CFrame.RightVector selectedRollTrack = Tracks.RollRight
	else rollVector = rootPart.CFrame.LookVector selectedRollTrack = Tracks.RollForward
	end

	if Tracks.Aiming then Tracks.Aiming:Stop(0.05) end
	if Tracks.Equip then Tracks.Equip:Stop(0.05) end
	if selectedRollTrack then selectedRollTrack:Play(0.1) end

	local startTime = os.clock()
	local moveConnection
	moveConnection = RunService.RenderStepped:Connect(function(deltaTime)
		if os.clock() - startTime < ROLL_DURATION and isEquipped then
			rootPart.CFrame = rootPart.CFrame + (rollVector * ROLL_SPEED * deltaTime)
		else
			moveConnection:Disconnect()
			if selectedRollTrack then selectedRollTrack:Stop(0.1) end

			isRolling = false
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			syncCombatState(humanoid)
		end
	end)
end

local function startReload(humanoid)
	if isReloading or not isEquipped or isRolling or currentAmmo == MAX_AMMO then return end

	isReloading = true
	isShooting = false 
	verifyAndCreateCrosshair()
	if crosshairObj then crosshairObj.Visible = false end

	if Tracks.Aiming then Tracks.Aiming:Stop(0.1) end
	if Tracks.Equip then Tracks.Equip:Stop(0.1) end

	TweenService:Create(humanoid, TweenInfo.new(0.15), {CameraOffset = Vector3.new(0, 0, 0)}):Play()
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	humanoid.AutoRotate = true
	TweenService:Create(camera, TweenInfo.new(0.15), {FieldOfView = 70}):Play()

	if Tracks.Reload then Tracks.Reload:Play(0.1) Tracks.Reload.Stopped:Wait() else task.wait(2) end

	currentAmmo = MAX_AMMO
	updateAmmoHUD()
	isReloading = false
	syncCombatState(humanoid)
end

local function fireWeapon(humanoid)
	if isReloading or not isEquipped or isRolling then return end
	if currentAmmo <= 0 then
		startReload(humanoid)
		return
	end

	currentAmmo = currentAmmo - 1
	updateAmmoHUD()

	local model = tool:FindFirstChildOfClass("Model")
	local barrel = model and (model:FindFirstChild("Muzzle") or model:FindFirstChild("Barrel") or model:FindFirstChild("BodyAttach")) or tool:FindFirstChild("BodyAttach")

	if barrel then
		local flash = Instance.new("PointLight")
		flash.Color = Color3.fromRGB(255, 200, 100)
		flash.Range = 12 flash.Brightness = 4 flash.Parent = barrel
		Debris:AddItem(flash, 0.02)
	end

	local viewportSize = camera.ViewportSize
	local screenRay = camera:ViewportPointToRay(viewportSize.X / 2, viewportSize.Y / 2)
	shootEvent:FireServer(barrel and barrel.Position or tool.Parent.HumanoidRootPart.Position, screenRay.Origin, screenRay.Direction)

	if Tracks.Shoot then Tracks.Shoot:Play(0.02, 1, 2) end
end

tool.Activated:Connect(function()
	local character = tool.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if isReloading or isShooting or isRolling or not humanoid then return end
	isShooting = true

	syncCombatState(humanoid) 

	task.spawn(function()
		while isShooting and isEquipped and not isReloading and not isRolling do
			fireWeapon(humanoid)
			task.wait(FIRE_RATE)
		end
	end)
end)

tool.Deactivated:Connect(function() 
	isShooting = false 
	local character = tool.Parent or player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then syncCombatState(humanoid) end 
end)

tool.Equipped:Connect(function()
	local character = tool.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not rootPart then return end

	isEquipped = true
	camera = workspace.CurrentCamera

	local pGui = player:FindFirstChild("PlayerGui")
	local gunGui = pGui and pGui:FindFirstChild("GunGui")
	patroniFrame = gunGui and gunGui:FindFirstChild("Patroni1Frame")
	patroniLabel = patroniFrame and patroniFrame:FindFirstChild("PatroniLabel")
	gunnameLabel = patroniFrame and patroniFrame:FindFirstChild("GunnameLabel")

	if patroniFrame then patroniFrame.Visible = true end

	-- Принудительно генерируем прицел при взятии оружия в руки
	verifyAndCreateCrosshair()
	updateAmmoHUD()

	for _, track in pairs(Tracks) do if track then track:Destroy() end end

	local animEquip = Instance.new("Animation") animEquip.AnimationId = ANIM_ID_EQUIP
	local animAim = Instance.new("Animation") animAim.AnimationId = ANIM_ID_AIMING
	local animReload = Instance.new("Animation") animReload.AnimationId = ANIM_ID_RELOAD
	local animShoot = Instance.new("Animation") animShoot.AnimationId = ANIM_ID_SHOOT
	local animRF = Instance.new("Animation") animRF.AnimationId = ANIM_ID_ROLL_FORWARD
	local animRB = Instance.new("Animation") animRB.AnimationId = ANIM_ID_ROLL_BACK
	local animRL = Instance.new("Animation") animRL.AnimationId = ANIM_ID_ROLL_LEFT
	local animRR = Instance.new("Animation") animRR.AnimationId = ANIM_ID_ROLL_RIGHT

	Tracks.Equip = humanoid:LoadAnimation(animEquip)
	Tracks.Aiming = humanoid:LoadAnimation(animAim)
	Tracks.Reload = humanoid:LoadAnimation(animReload)
	Tracks.Shoot = humanoid:LoadAnimation(animShoot)
	Tracks.RollForward = humanoid:LoadAnimation(animRF)
	Tracks.RollBack = humanoid:LoadAnimation(animRB)
	Tracks.RollLeft = humanoid:LoadAnimation(animRL)
	Tracks.RollRight = humanoid:LoadAnimation(animRR)

	Tracks.Equip.Priority = Enum.AnimationPriority.Action
	Tracks.Aiming.Priority = Enum.AnimationPriority.Action2
	Tracks.Reload.Priority = Enum.AnimationPriority.Action3 
	Tracks.Shoot.Priority = Enum.AnimationPriority.Action4  

	Tracks.RollForward.Priority = Enum.AnimationPriority.Action4
	Tracks.RollBack.Priority = Enum.AnimationPriority.Action4
	Tracks.RollLeft.Priority = Enum.AnimationPriority.Action4
	Tracks.RollRight.Priority = Enum.AnimationPriority.Action4

	Tracks.Equip.Looped = true Tracks.Aiming.Looped = true
	Tracks.RollForward.Looped = false Tracks.RollBack.Looped = false Tracks.RollLeft.Looped = false Tracks.RollRight.Looped = false

	if Tracks.Equip then Tracks.Equip:Play(0.1) end
	syncCombatState(humanoid)

	local turnConnection = RunService.RenderStepped:Connect(function()
		if isEquipped and (isAiming or isShooting) and rootPart and camera and not isRolling then
			local lookVector = camera.CFrame.LookVector
			local targetAngle = math.atan2(-lookVector.X, -lookVector.Z)

			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			rootPart.CFrame = CFrame.new(rootPart.Position) * CFrame.Angles(0, targetAngle, 0)
		end
	end)
	table.insert(connections, turnConnection)

	local inputBeganConn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not isEquipped then return end

		if input.UserInputType == Enum.UserInputType.MouseButton2 and not isReloading and not isRolling then
			isAiming = true
			character:SetAttribute("IsAimingWeapon", true)
			syncCombatState(humanoid)

		elseif input.KeyCode == Enum.KeyCode.Space and (isAiming or isShooting) and not isReloading and not isRolling then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) 
			performDirectionalRoll(humanoid, rootPart)

		elseif input.KeyCode == Enum.KeyCode.R then
			startReload(humanoid)
		end
	end)
	table.insert(connections, inputBeganConn)

	local inputEndedConn = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 and isAiming then
			isAiming = false
			character:SetAttribute("IsAimingWeapon", false)
			syncCombatState(humanoid)
		end
	end)
	table.insert(connections, inputEndedConn)
end)

tool.Unequipped:Connect(function()
	isEquipped = false isAiming = false isReloading = false isShooting = false isRolling = false lastRollTime = 0
	if crosshairObj then crosshairObj.Visible = false end
	if patroniFrame then patroniFrame.Visible = false end

	for _, track in pairs(Tracks) do if track then track:Stop(0) track:Destroy() end end
	Tracks = {}
	for _, conn in ipairs(connections) do if conn then conn:Disconnect() end end
	connections = {}
	camera.FieldOfView = 70

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then humanoid.AutoRotate = true humanoid.CameraOffset = Vector3.new(0, 0, 0) humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true) end
	crosshairObj = nil patroniFrame = nil patroniLabel = nil gunnameLabel = nil
end)
