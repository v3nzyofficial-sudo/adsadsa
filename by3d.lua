мlocal UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local menuFrame = script.Parent
local cancelButton = menuFrame:WaitForChild("CancelButton")

-- Ищем созданную тобой кнопку Назад
local backButton = menuFrame:WaitForChild("BackButton")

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
local HANDSHAKE_ANIM_ID = "rbxassetid://507770239" -- ID стандартной анимации рукопожатия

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

-- ================= НАСТРОЙКА СТРАНИЦ МЕНЮ =================
local mainPageButtons = {}
local interactionPageButtons = {}

-- Автоматически находим или создаем кнопку "Рукопожатие"
local handshakeButton = menuFrame:FindFirstChild("HandshakeButton")
if not handshakeButton then
	handshakeButton = Instance.new("TextButton")
	handshakeButton.Name = "HandshakeButton"
	handshakeButton.Size = UDim2.new(1, -20, 0, 40)
	handshakeButton.Text = "🤝 Рукопожатие"
	handshakeButton.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	handshakeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	handshakeButton.TextSize = 16
	handshakeButton.Font = Enum.Font.SourceSansBold
	handshakeButton.Visible = false
	handshakeButton.Parent = menuFrame

	local stroke = Instance.new("UIStroke", handshakeButton)
	stroke.Thickness = 1
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.Transparency = 0.8
end

-- Регистрируем кнопки страниц в таблицы
if not table.find(interactionPageButtons, handshakeButton) then
	table.insert(interactionPageButtons, handshakeButton)
end
if not table.find(interactionPageButtons, backButton) then
	table.insert(interactionPageButtons, backButton)
end

-- Функция для быстрого переключения страниц видимости
local function showPage(pageName)
	if pageName == "Main" then
		for _, b in ipairs(interactionPageButtons) do b.Visible = false end
		for _, b in ipairs(mainPageButtons) do b.Visible = true end
	elseif pageName == "Interaction" then
		for _, b in ipairs(mainPageButtons) do b.Visible = false end
		for _, b in ipairs(interactionPageButtons) do b.Visible = true end
	end
end
-- =============================================================

-- ================= НАСТРОЙКА ПЛАВНЫХ АНИМАЦИЙ =================
local menuTweenInfo = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local menuOpenTween = TweenService:Create(menuFrame, menuTweenInfo, {Size = UDim2.new(0, 390, 0, 390)})
local menuCloseTween = TweenService:Create(menuFrame, menuTweenInfo, {Size = UDim2.new(0, 0, 0, 0)})
local blurOpenTween = TweenService:Create(blurEffect, menuTweenInfo, {Size = 15})
local blurCloseTween = TweenService:Create(blurEffect, menuTweenInfo, {Size = 0})

-- Твоя оригинальная функция плавного растворения паспорта (без изменений)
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

-- Функция принудительного локального заполнения и открытия паспорта
local function openPassportLocally(ownerUser, username, staticId, regDate, age, faction)
	if not passportFrame then return end
	pcall(function()
		local content = Players:GetUserThumbnailAsync(ownerUser, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size180x180)
		if avatarImage then avatarImage.Image = content end
	end)

	local nameLabel = passportFrame:FindFirstChild("NameLabel")
	local staticLabel = passportFrame:FindFirstChild("StaticLabel")
	local dateLabel = passportFrame:FindFirstChild("DateLabel")
	local ageLabel = passportFrame:FindFirstChild("AgeLabel")

	if nameLabel then nameLabel.Text = "Имя Фамилия:\n" .. username end
	if staticLabel then staticLabel.Text = "Static ID:\n" .. tostring(staticId) end
	if dateLabel then dateLabel.Text = "Дата выдачи:\n" .. regDate end
	if ageLabel then ageLabel.Text = "Возраст:\n" .. tostring(age) end

	local labelsFound = {}
	for _, label in ipairs(passportFrame:GetChildren()) do
		if label:IsA("TextLabel") and (label.Text == "Label" or label.Name == "LivingLabel" or label.Name == "SignatureLabel" or string.find(label.Text, "Прописка")) then
			table.insert(labelsFound, label)
		end
	end

	table.sort(labelsFound, function(a, b)
		return a.AbsolutePosition.Y < b.AbsolutePosition.Y
	end)

	-- Точная фиксация индексов Lua-таблицы, чтобы прописка не пропадала
	if labelsFound[1] then
		labelsFound[1].Text = "Прописка:\n" .. faction
		labelsFound[1].Name = "LivingLabel"
	end

	if labelsFound[2] then
		local firstLetter = string.sub(username, 1, 1):upper()
		labelsFound[2].Text = firstLetter .. "." .. username .. "~"
		labelsFound[2].Name = "SignatureLabel"
	end

	passportFrame.Size = UDim2.new(0, 450, 0, 280)
	tweenPassportTransparency(1, 0)
	passportFrame.Visible = true
	tweenPassportTransparency(0, 0.25)
end

-- Запуск трека анимации строго ОДИН раз
local function playHandshakeAnimation(character)
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local anim = Instance.new("Animation")
		anim.AnimationId = HANDSHAKE_ANIM_ID

		local track = humanoid:LoadAnimation(anim)
		track.Looped = false 
		track:Play()

		track.Stopped:Connect(function()
			track:Destroy()
			anim:Destroy()
		end)
	end
end

-- ВСПЛЫВАЮЩЕЕ ИНФОРМАЦИОННОЕ УВЕДОМЛЕНИЕ О РЕЗУЛЬТАТЕ (В СТИЛЕ MAJESTIC RP)
local function showMajesticStatusNotification(messageText)
	local statusGui = Instance.new("ScreenGui", playerGui)
	statusGui.Name = "MajesticStatusGui"

	local frame = Instance.new("Frame", statusGui)
	frame.Size = UDim2.new(0, 420, 0, 55)
	frame.Position = UDim2.new(0.5, -210, 1, 50) 
	frame.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0

	local corners = Instance.new("UICorner", frame)
	corners.CornerRadius = UDim.new(0, 8)

	local sideLine = Instance.new("Frame", frame)
	sideLine.Size = UDim2.new(0, 4, 1, 0)
	sideLine.Position = UDim2.new(0, 0, 0, 0)
	sideLine.BackgroundColor3 = Color3.fromRGB(46, 204, 113) 
	sideLine.BorderSizePixel = 0
	local lineCorner = Instance.new("UICorner", sideLine)
	lineCorner.CornerRadius = UDim.new(0, 8)

	local txt = Instance.new("TextLabel", frame)
	txt.Size = UDim2.new(1, -30, 1, 0)
	txt.Position = UDim2.new(0, 15, 0, 0)
	txt.Text = messageText
	txt.TextColor3 = Color3.fromRGB(240, 240, 240)
	txt.TextSize = 14
	txt.Font = Enum.Font.GothamMedium
	txt.RichText = true
	txt.TextWrapped = true
	txt.TextXAlignment = Enum.TextXAlignment.Left
	txt.BackgroundTransparency = 1

	TweenService:Create(frame, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, -210, 0.85, 0)}):Play()

	task.delay(3, function()
		if frame and frame.Parent then
			local hideTween = TweenService:Create(frame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(0.5, -210, 1, 50)})
			hideTween:Play()
			hideTween.Completed:Connect(function()
				statusGui:Destroy()
			end)
		end
	end)
end

-- ВСПЛЫВАЮЩЕЕ ПРЕДЛОЖЕНИЕ В СТИЛЕ MAJESTIC RP (ВНИЗУ ЭКРАНА С ВЫБОРОМ Y/N)
local function showMajesticInvite(targetIdOrName, inviteType, callback)
	local inviteGui = Instance.new("ScreenGui", playerGui)
	inviteGui.Name = "MajesticInviteGui"

	local frame = Instance.new("Frame", inviteGui)
	frame.Size = UDim2.new(0, 460, 0, 75)
	frame.Position = UDim2.new(0.5, -230, 1, 50) 
	frame.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0

	local corners = Instance.new("UICorner", frame)
	corners.CornerRadius = UDim.new(0, 8)

	local sideLine = Instance.new("Frame", frame)
	sideLine.Size = UDim2.new(0, 4, 1, -4) 
	sideLine.Position = UDim2.new(0, 0, 0, 0)
	sideLine.BackgroundColor3 = Color3.fromRGB(230, 30, 70) 
	sideLine.BorderSizePixel = 0
	local lineCorner = Instance.new("UICorner", sideLine)
	lineCorner.CornerRadius = UDim.new(0, 4)

	local targetDisplayString = ""
	if string.sub(tostring(targetIdOrName), 1, 1) == "#" then
		targetDisplayString = "<font color='rgb(230,30,70)'>" .. tostring(targetIdOrName) .. "</font>"
	else
		targetDisplayString = "<font color='rgb(230,30,70)'>#" .. tostring(targetIdOrName) .. "</font>"
	end

	local messageText = ""
	if inviteType == "Handshake" then
		messageText = "Игрок " .. targetDisplayString .. " предлагает вам пожать руку."
	elseif inviteType == "Passport" then
		messageText = "Игрок " .. targetDisplayString .. " хочет показать вам свои документы."
	end

	local txt = Instance.new("TextLabel", frame)
	txt.Size = UDim2.new(1, -125, 1, -6) 
	txt.Position = UDim2.new(0, 15, 0, 0)
	txt.Text = messageText
	txt.TextColor3 = Color3.fromRGB(240, 240, 240)
	txt.TextSize = 14
	txt.Font = Enum.Font.GothamMedium
	txt.RichText = true
	txt.TextWrapped = true 
	txt.TextXAlignment = Enum.TextXAlignment.Left
	txt.TextYAlignment = Enum.TextYAlignment.Center
	txt.BackgroundTransparency = 1

	local keysFrame = Instance.new("Frame", frame)
	keysFrame.Size = UDim2.new(0, 95, 1, -6)
	keysFrame.Position = UDim2.new(1, -100, 0, 0)
	keysFrame.BackgroundTransparency = 1

	local function createKeyIcon(text, color, posX)
		local key = Instance.new("TextLabel", keysFrame)
		key.Size = UDim2.new(0, 32, 0, 32)
		key.Position = UDim2.new(0, posX, 0.5, -16)
		key.BackgroundColor3 = color
		key.Text = text
		key.TextColor3 = Color3.fromRGB(255, 255, 255)
		key.TextSize = 14
		key.Font = Enum.Font.GothamBold
		local c = Instance.new("UICorner", key)
		c.CornerRadius = UDim.new(0, 6)
		return key
	end

	createKeyIcon("Y", Color3.fromRGB(46, 204, 113), 5)  
	createKeyIcon("N", Color3.fromRGB(231, 76, 60), 47)  

	local progressBar = Instance.new("Frame", frame)
	progressBar.Size = UDim2.new(1, 0, 0, 4)
	progressBar.Position = UDim2.new(0, 0, 1, -4)
	progressBar.BackgroundColor3 = Color3.fromRGB(230, 30, 70)
	progressBar.BorderSizePixel = 0
	progressBar.ZIndex = 2

	TweenService:Create(frame, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, -230, 0.82, 0)}):Play()
	TweenService:Create(progressBar, TweenInfo.new(10, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 0, 4)}):Play()

	local inputConnection
	local function closeInvite(result)
		if inputConnection then inputConnection:Disconnect() end
		local hideTween = TweenService:Create(frame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(0.5, -230, 1, 50)})
		hideTween:Play()
		hideTween.Completed:Connect(function()
			inviteGui:Destroy()
		end)
		callback(result)
	end

	inputConnection = UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.KeyCode == Enum.KeyCode.Y then
			closeInvite(true)
		elseif input.KeyCode == Enum.KeyCode.N then
			closeInvite(false)
		end
	end)

	task.delay(10, function()
		if inviteGui and inviteGui.Parent then
			closeInvite(false)
		end
	end)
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

local function getBotStaticID(npcName)
	local hash = 0
	for i = 1, #npcName do hash = hash + string.byte(npcName, i) end
	math.randomseed(hash)
	return tostring(math.random(1000, 9999))
end

local function openMenu()
	if isMenuOpen or (inventoryFrame and inventoryFrame.Visible) or (passportFrame and passportFrame.Visible) then return end

	local target = getClosestEntity()
	if not target then return end

	currentTarget = target 
	isMenuOpen = true

	showPage("Main")

	menuFrame.Size = UDim2.new(0, 0, 0, 0)
	menuFrame.Visible = true
	blurEffect.Enabled = true

	if openSound then openSound:Play() end
	menuOpenTween:Play()
	blurOpenTween:Play()
end

local function closeMenu(playedByClick)
	if not isMenuOpen then return end
	isMenuOpen = false

	if not playedByClick and closeSound then closeSound:Play() end

	menuCloseTween:Play()
	blurCloseTween:Play()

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

-- Индексация кнопок, настройка дизайна, логики анимаций и кликов по страницам
for _, button in ipairs(menuFrame:GetChildren()) do
	if button:IsA("TextButton") and button ~= cancelButton then

		if button.Text == "Взаимодействие" or button.Name == "InteractionCategoryButton" then
			button.Name = "InteractionCategoryButton"
			if not table.find(mainPageButtons, button) then table.insert(mainPageButtons, button) end
		elseif button ~= handshakeButton and button ~= backButton then
			if not table.find(mainPageButtons, button) then table.insert(mainPageButtons, button) end
		end

		button.MouseEnter:Connect(function()
			TweenService:Create(button, TweenInfo.new(0.1), {TextStrokeTransparency = 0.5, TextColor3 = Color3.fromRGB(0, 170, 255)}):Play()
		end)
		button.MouseLeave:Connect(function()
			TweenService:Create(button, TweenInfo.new(0.1), {TextStrokeTransparency = 1, TextColor3 = Color3.fromRGB(255, 255, 255)}):Play()
		end)

		button.MouseButton1Click:Connect(function()
			if clickSound then clickSound:Play() end

			if button.Name == "InteractionCategoryButton" then
				showPage("Interaction")
				return
			end

			if button == backButton then
				showPage("Main")
				return
			end

			if currentTarget then
				local displayName = currentTarget.Name
				local targetPlayer = Players:GetPlayerFromCharacter(currentTarget)

				if targetPlayer then
					local staticID = targetPlayer:WaitForChild("StaticID", 3)
					if staticID then displayName = "ID: " .. tostring(staticID.Value) end
				end

				if button == handshakeButton then
					if targetPlayer then
						interactionEvent:FireServer("SendHandshakeInvite", targetPlayer)
					else
						local savedTarget = currentTarget 
						local botStatic = getBotStaticID(savedTarget.Name)
						showMajesticInvite(botStatic, "Handshake", function(accepted)
							if accepted then
								playHandshakeAnimation(player.Character)
								playHandshakeAnimation(savedTarget)
								showMajesticStatusNotification("Игрок <font color='rgb(46, 204, 113)'>#" .. botStatic .. "</font> согласился на рукопожатие!")
							end
						end)
					end
				else
					if targetPlayer then
						interactionEvent:FireServer("ShowDocs", displayName)
					else
						local savedTarget = currentTarget
						local botStatic = getBotStaticID(savedTarget.Name)
						showMajesticInvite(botStatic, "Passport", function(accepted)
							if accepted then
								local myStaticId = player:FindFirstChild("StaticID") and player.StaticID.Value or 1234
								openPassportLocally(player.UserId, player.Name, myStaticId, "17.05.2026", 25, "Гражданский")
								showMajesticStatusNotification("Игрок <font color='rgb(46, 204, 113)'>#" .. botStatic .. "</font> просмотрел ваши документы!")
							end
						end)
					end
				end
				closeMenu(true)
			end
		end)
	end
end

-- Сетевые ивенты
interactionEvent.OnClientEvent:Connect(function(type, data, extraData)
	if type == "PassportViewedNotify" and data then
		local staticVal = data:FindFirstChild("StaticID") and tostring(data.StaticID.Value) or data.Name
		showMajesticStatusNotification("Игрок <font color='rgb(46, 204, 113)'>#" .. staticVal .. "</font> просмотрел ваши документы!")
		return
	end

	if type == "ReceivePassportInvite" and data then
		local senderStatic = data:FindFirstChild("StaticID") and tostring(data.StaticID.Value) or data.Name
		showMajesticInvite(senderStatic, "Passport", function(accepted)
			if accepted then
				interactionEvent:FireServer("AcceptPassportDocs", data)
			end
		end)
		return
	end

	if type == "OpenPassportUI" and data and passportFrame then
		openPassportLocally(data.OwnerUserId, data.Username, data.StaticID, data.RegDate, data.Age, data.Faction)

	elseif type == "ReceiveHandshakeInvite" and data then
		local senderStatic = data:FindFirstChild("StaticID") and tostring(data.StaticID.Value) or data.Name
		showMajesticInvite(senderStatic, "Handshake", function(accepted)
			interactionEvent:FireServer("HandshakeResponse", data, accepted)
		end)

	elseif type == "PlayHandshake" and data and extraData then
		if data == player or data.Name == player.Name then
			local receiverStatic = extraData:FindFirstChild("StaticID") and tostring(extraData.StaticID.Value) or extraData.Name
			showMajesticStatusNotification("Игрок <font color='rgb(46, 204, 113)'>#" .. receiverStatic .. "</font> согласился на рукопожатие!")
		end

		local char1 = data.Character or data
		local char2 = extraData.Character or extraData
		playHandshakeAnimation(char1)
		playHandshakeAnimation(char2)
	end
end)

if closePassportBtn then
	closePassportBtn.MouseButton1Click:Connect(function()
		if clickSound then clickSound:Play() end
		tweenPassportTransparency(1, 0.2)
		task.wait(0.2)
		passportFrame.Visible = false
	end)
end

-- ================= ИНТЕЛЛЕКТУАЛЬНЫЙ КОНТРОЛЬ КУРСОРA И КАМЕРЫ =================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local pGui = localPlayer:WaitForChild("PlayerGui")

-- Функция безопасной проверки видимости фреймов меню/инвентаря
local function isFrameVisible(frame)
	return frame and typeof(frame) == "Instance" and frame:IsA("GuiObject") and frame.Visible and frame.Parent ~= nil
end

-- Функция проверки наличия и включенности ScreenGui (для Majestic)
local function isGuiEnabled(guiName)
	local gui = pGui:FindFirstChild(guiName)
	return gui and gui:IsA("ScreenGui") and gui.Enabled
end

local function isAnyInterfaceVisible()
	-- Проверка основных UI (меню, паспорт, инвентарь)
	local menuActive = isFrameVisible(menuFrame)
	local passportActive = isFrameVisible(passportFrame)
	local inventoryActive = isFrameVisible(inventoryFrame)

	-- Проверка интерфейсов Majestic через безопасную функцию
	local deathActive = isGuiEnabled("MajesticDeathScreen")
	local inviteActive = isGuiEnabled("MajesticInviteGui") or isGuiEnabled("HandshakeInviteGui") or isGuiEnabled("MajesticStatusGui")

	return (menuActive or passportActive or inventoryActive or deathActive or inviteActive)
end

RunService.RenderStepped:Connect(function()
	if isAnyInterfaceVisible() then
		-- Если интерфейс открыт, освобождаем мышь
		if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
		UserInputService.MouseIconEnabled = true
	else
		-- Если всё закрыто, намертво блокируем в центре и скрываем
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
	end
end)
