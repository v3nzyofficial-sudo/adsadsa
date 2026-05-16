local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local menuFrame = script.Parent
local cancelButton = menuFrame:WaitForChild("CancelButton")

-- Безопасный поиск звуков (если их нет, скрипт не упадет)
local openSound = menuFrame:FindFirstChild("OpenSound") or script:FindFirstChild("OpenSound")
local closeSound = menuFrame:FindFirstChild("CloseSound") or script:FindFirstChild("CloseSound")
local clickSound = menuFrame:FindFirstChild("ClickSound") or script:FindFirstChild("ClickSound")

local screenGui = menuFrame.Parent
local notifFrame = screenGui:FindFirstChild("NotificationFrame")
local msgLabel = notifFrame and notifFrame:FindFirstChild("MessageLabel")
local timerBar = notifFrame and notifFrame:FindFirstChild("TimerBar")

-- Ссылки на паспорт
local playerGui = player:WaitForChild("PlayerGui")
local passportGui = playerGui:FindFirstChild("PassportGui")
local passportFrame = passportGui and passportGui:FindFirstChild("PassportFrame")
local avatarImage = passportFrame and passportFrame:FindFirstChild("AvatarImage")
local closePassportBtn = passportFrame and passportFrame:FindFirstChild("ClosePassport")

local inventoryGui = playerGui:FindFirstChild("InventoryGui")
local inventoryFrame = inventoryGui and inventoryGui:FindFirstChild("InventoryFrame")

local interactionEvent = ReplicatedStorage:WaitForChild("InteractionEvent")

local ACTIVATION_KEY = Enum.KeyCode.G
local MAX_DISTANCE = 15

local isMenuOpen = false
local currentTarget = nil 

-- Настройка Blur-эффекта для заднего фона
local blurEffect = Lighting:FindFirstChild("MenuBlur")
if not blurEffect then
	blurEffect = Instance.new("BlurEffect")
	blurEffect.Name = "MenuBlur"
	blurEffect.Size = 0
	blurEffect.Enabled = false
	blurEffect.Parent = Lighting
end

-- ================= НАСТРОЙКА ПЛАВНЫХ АНИМАЦИЙ =================
local menuTweenInfo = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local menuOpenTween = TweenService:Create(menuFrame, menuTweenInfo, {Size = UDim2.new(0, 390, 0, 390)})
local menuCloseTween = TweenService:Create(menuFrame, menuTweenInfo, {Size = UDim2.new(0, 0, 0, 0)})
local blurOpenTween = TweenService:Create(blurEffect, menuTweenInfo, {Size = 15})
local blurCloseTween = TweenService:Create(blurEffect, menuTweenInfo, {Size = 0})

-- Функция плавного растворения паспорта (Fade In / Fade Out)
local function tweenPassportTransparency(targetTransparency, duration)
	if not passportFrame then return end
	local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	-- Анимируем фон
	TweenService:Create(passportFrame, tweenInfo, {BackgroundTransparency = targetTransparency == 1 and 1 or 0}):Play()

	-- Анимируем все тексты и обводки внутри ID-карты
	for _, child in ipairs(passportFrame:GetChildren()) do
		if child:IsA("TextLabel") or child:IsA("TextButton") then
			TweenService:Create(child, tweenInfo, {TextTransparency = targetTransparency}):Play()
			if child:IsA("TextButton") and child.Name ~= "ClosePassport" then
				TweenService:Create(child, tweenInfo, {BackgroundTransparency = targetTransparency == 1 and 1 or 0.3}):Play()
			end
		elseif child == avatarImage and avatarImage:IsA("ImageLabel") then
			TweenService:Create(child, tweenInfo, {ImageTransparency = targetTransparency}):Play()
		elseif child:IsA("UIStroke") then
			TweenService:Create(child, tweenInfo, {Transparency = targetTransparency}):Play()
		end
	end
end
-- =============================================================

local function getClosestEntity()
	local character = player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then return nil end
	local myPos = character.HumanoidRootPart.Position
	local closestTarget = nil
	local shortestDistance = MAX_DISTANCE

	for _, obj in ipairs(workspace:GetChildren()) do
		if obj:IsA("Model") and obj ~= character then
			local rootPart = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head")
			if rootPart then
				local dist = (myPos - rootPart.Position).Magnitude
				if dist < shortestDistance then
					shortestDistance = dist
					closestTarget = obj
				end
			end
		end
	end
	return closestTarget
end

local function openMenu()
	if isMenuOpen or (inventoryFrame and inventoryFrame.Visible) or (passportFrame and passportFrame.Visible) then return end

	local target = getClosestEntity()
	if not target then return end

	currentTarget = target 
	isMenuOpen = true

	menuFrame.Size = UDim2.new(0, 0, 0, 0)
	menuFrame.Visible = true
	blurEffect.Enabled = true

	if openSound then openSound:Play() end
	menuOpenTween:Play()
	blurOpenTween:Play()

	UserInputService.MouseIconEnabled = true
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
end

local function closeMenu(playedByClick)
	if not isMenuOpen then return end
	isMenuOpen = false

	if not playedByClick and closeSound then closeSound:Play() end

	menuCloseTween:Play()
	blurCloseTween:Play()

	UserInputService.MouseIconEnabled = false

	local connection
	connection = menuCloseTween.Completed:Connect(function()
		if not isMenuOpen then
			menuFrame.Visible = false
			blurEffect.Enabled = false
		end
		connection:Disconnect()
	end)
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == ACTIVATION_KEY then openMenu() end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == ACTIVATION_KEY then closeMenu(false) end
end)

if cancelButton then
	cancelButton.MouseButton1Click:Connect(function() 
		if clickSound then clickSound:Play() end
		closeMenu(true) 
	end)
end

-- Наведение на кнопки меню
for _, button in ipairs(menuFrame:GetChildren()) do
	if button:IsA("TextButton") and button ~= cancelButton then
		button.MouseEnter:Connect(function()
			TweenService:Create(button, TweenInfo.new(0.1), {TextStrokeTransparency = 0.5, TextColor3 = Color3.fromRGB(0, 170, 255)}):Play()
		end)
		button.MouseLeave:Connect(function()
			TweenService:Create(button, TweenInfo.new(0.1), {TextStrokeTransparency = 1, TextColor3 = Color3.fromRGB(255, 255, 255)}):Play()
		end)

		button.MouseButton1Click:Connect(function()
			if currentTarget then
				if clickSound then clickSound:Play() end
				local displayName = currentTarget.Name
				local targetPlayer = Players:GetPlayerFromCharacter(currentTarget)

				if targetPlayer then
					local staticID = targetPlayer:WaitForChild("StaticID", 3)
					if staticID then displayName = "ID: " .. tostring(staticID.Value) end
				end

				interactionEvent:FireServer("ShowDocs", displayName)
				closeMenu(true)
			end
		end)
	end
end

-- Плавное появление паспорта + Сортировка по высоте Y
interactionEvent.OnClientEvent:Connect(function(type, data)
	if type == "OpenPassportUI" and data and passportFrame then
		pcall(function()
			local content = Players:GetUserThumbnailAsync(data.OwnerUserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size180x180)
			if avatarImage then avatarImage.Image = content end
		end)

		local nameLabel = passportFrame:FindFirstChild("NameLabel")
		local staticLabel = passportFrame:FindFirstChild("StaticLabel")
		local dateLabel = passportFrame:FindFirstChild("DateLabel")
		local ageLabel = passportFrame:FindFirstChild("AgeLabel")

		if nameLabel then nameLabel.Text = "Имя Фамилия:\n" .. data.Username end
		if staticLabel then staticLabel.Text = "Static ID:\n" .. tostring(data.StaticID) end
		if dateLabel then dateLabel.Text = "Дата выдачи:\n" .. data.RegDate end
		if ageLabel then ageLabel.Text = "Возраст:\n" .. tostring(data.Age) end

		-- [СВЕРХТОЧНАЯ СОРТИРОВКА]: Собираем обе заглушки
		local labelsFound = {}
		for _, label in ipairs(passportFrame:GetChildren()) do
			if label:IsA("TextLabel") and (label.Text == "Label" or label.Name == "LivingLabel" or label.Name == "SignatureLabel" or string.find(label.Text, "Прописка")) then
				table.insert(labelsFound, label)
			end
		end

		-- Сортируем их сверху вниз по реальной высоте на экране
		table.sort(labelsFound, function(a, b)
			return a.AbsolutePosition.Y < b.AbsolutePosition.Y
		end)

		-- Верхний фрейм получает прописку, а нижний — закорючку подписи
		if labelsFound[1] then
			labelsFound[1].Text = "Прописка:\n" .. data.Faction
			labelsFound[1].Name = "LivingLabel"
		end

		if labelsFound[2] then
			local firstLetter = string.sub(data.Username, 1, 1):upper()
			labelsFound[2].Text = firstLetter .. "." .. data.Username .. "~"
			labelsFound[2].Name = "SignatureLabel"
		end

		-- Запускаем плавное проявление паспорта из прозрачности
		passportFrame.Size = UDim2.new(0, 450, 0, 280)
		tweenPassportTransparency(1, 0)
		passportFrame.Visible = true
		tweenPassportTransparency(0, 0.25)

		UserInputService.MouseIconEnabled = true
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
end)

if closePassportBtn then
	closePassportBtn.MouseButton1Click:Connect(function()
		if clickSound then clickSound:Play() end
		UserInputService.MouseIconEnabled = false

		tweenPassportTransparency(1, 0.2)
		task.wait(0.2)
		passportFrame.Visible = false
	end)
end
