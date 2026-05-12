local UIS = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Player = game:GetService("Players").LocalPlayer
local Camera = workspace.CurrentCamera

if CoreGui:FindFirstChild("By3dRedux") then CoreGui.By3dRedux:Destroy() end

-- ГЛАВНОЕ ОКНО (PREMIUM MONO)
local sg = Instance.new("ScreenGui", CoreGui); sg.Name = "By3dRedux"
local f = Instance.new("Frame", sg)
f.Size = UDim2.new(0, 390, 0, 530); f.Position = UDim2.new(0.5, -195, 0.5, -265)
f.BackgroundColor3 = Color3.fromRGB(5, 5, 5); f.ClipsDescendants = true; f.Active = true
Instance.new("UICorner", f).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", f).Color = Color3.new(1, 1, 1)

-- КАСТОМНЫЙ ДРАГ (БЕЗ ТРЯСКИ)
local dragging, dragInput, dragStart, startPos
f.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true; dragStart = i.Position; startPos = f.Position; i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dragging = false end end) end end)
f.InputChanged:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseMovement then dragInput = i end end)
UIS.InputChanged:Connect(function(i) if i == dragInput and dragging then local d = i.Position - dragStart; f.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y) end end)

-- ЧАСТИЦЫ
local pCont = Instance.new("Frame", f); pCont.Size = UDim2.new(1,0,1,0); pCont.BackgroundTransparency = 1; pCont.ZIndex = 1
task.spawn(function()
    while task.wait(0.2) do
        if not f.Visible then task.wait(1) continue end
        local p = Instance.new("Frame", pCont); local s = math.random(1,3)
        p.Size = UDim2.new(0,s,0,s); p.BackgroundColor3 = Color3.new(1,1,1); p.BorderSizePixel = 0
        p.Position = UDim2.new(math.random(), 0, 1.1, 0); Instance.new("UICorner", p).CornerRadius = UDim.new(1,0)
        TweenService:Create(p, TweenInfo.new(math.random(4,8), Enum.EasingStyle.Linear), {Position = UDim2.new(math.random(),0,-0.1,0), BackgroundTransparency = 1}):Play()
        game:GetService("Debris"):AddItem(p, 8)
    end
end)

-- ПЕРЕМЕННЫЕ
local CurShot, CurHS, CurWhiz, CurSkin = "130113322", "565932594", "131070494", ""
local VolShot, VolHS, VolWhiz, PSize = 1, 1, 1, 1
local AutoShot, AutoHS, AutoWhiz, AutoClean, WhiteGun = false, false, false, false, false
local SndCache = {}
local HitFX = {blood=1, egoist=1, xmas=1, cross=1, hit=1}

-- СТАРАЯ ЛОГИКА (БЕЗОПАСНАЯ ЗАГРУЗКА)
local function formatSnd(str)
    if str == "" then return "" end
    if str:find("%a") or str:find("%.") then
        if SndCache[str] then return SndCache[str] end
        if getcustomasset then local ok, res = pcall(function() return getcustomasset(str) end) if ok then SndCache[str] = res return res end end
    end
    return "rbxassetid://" .. str:gsub("%D", "")
end

local function applySnd(v)
    if not v:IsA("Sound") then return end
    local n = v.Name:lower()
    if AutoShot and (n:find("shot") or n:find("fire")) then v.SoundId = formatSnd(CurShot) v.Volume = VolShot end
    if AutoHS and (n:find("head hs") or n:find("hs") or n:find("headshot") or n:find("kill")) then v.SoundId = formatSnd(CurHS) v.Volume = VolHS end
    if AutoWhiz and (n:find("whiz") or n:find("whistle") or n:find("flyby")) then v.SoundId = formatSnd(CurWhiz) v.Volume = VolWhiz end
end

-- СТАРАЯ ОЧИСТКА (АГРЕССИВНАЯ)
local function applyClean(v)
    if not AutoClean then return end
    local n = v.Name:lower()
    for e,_ in pairs(HitFX) do if n:find(e) then return end end
    if v:IsA("Beam") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("ParticleEmitter") then
        if n:find("bullet") or n:find("tracer") or n:find("trail") or n:find("smoke") or n:find("flash") or n:find("muzzle") then v:Destroy() end
    elseif v:IsA("Decal") or v:IsA("Texture") then v:Destroy()
    elseif v:IsA("BasePart") and n:find("bullet") and not v:FindFirstAncestorOfClass("Tool") then v.Transparency = 1 v.CanCollide = false end
end

local function applyWhite(v)
    if not WhiteGun or not v:IsA("BasePart") then return end
    local n = v.Name:lower()
    if (n:find("head") or n:find("arm") or n:find("leg") or n:find("torso") or n:find("hair")) and v.Parent == Player.Character then return end
    v.Color = Color3.new(1, 1, 1); v.Material = Enum.Material.SmoothPlastic
    if v:IsA("MeshPart") then v.TextureID = "" end
    for _, c in pairs(v:GetChildren()) do if c:IsA("SpecialMesh") then c.TextureId = "" elseif c:IsA("SurfaceAppearance") then c:Destroy() end end
end

-- UI BUILDER (LAYOUT ORDER)
local tCont = Instance.new("Frame", f); tCont.Size = UDim2.new(1,0,0,35); tCont.Position = UDim2.new(0,0,0,45); tCont.BackgroundColor3 = Color3.fromRGB(15,15,15); tCont.BorderSizePixel = 0; tCont.ZIndex = 5
local tabs = { Map = Instance.new("ScrollingFrame", f), GunMod = Instance.new("ScrollingFrame", f), Others = Instance.new("ScrollingFrame", f) }
local tabButtons = {}
local oIdx = 0

for name, frame in pairs(tabs) do
    frame.Size = UDim2.new(1, -20, 0, 440); frame.Position = UDim2.new(0, 10, 0, 85); frame.BackgroundTransparency = 1; frame.Visible = (name == "Map"); frame.ScrollBarThickness = 0; frame.ZIndex = 10
    local l = Instance.new("UIListLayout", frame); l.Padding = UDim.new(0, 12); l.HorizontalAlignment = Enum.HorizontalAlignment.Center; l.SortOrder = Enum.SortOrder.LayoutOrder
    l:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() frame.CanvasSize = UDim2.new(0,0,0, l.AbsoluteContentSize.Y + 40) end)
end

local function createInp(ph, p) oIdx = oIdx + 1; local i = Instance.new("TextBox", p); i.PlaceholderText = ph; i.Text = ""; i.Size = UDim2.new(0, 350, 0, 30); i.BackgroundColor3 = Color3.fromRGB(20, 20, 20); i.TextColor3 = Color3.new(1, 1, 1); i.LayoutOrder = oIdx; i.ZIndex = 11; Instance.new("UICorner", i).CornerRadius = UDim.new(0, 6); return i end
local function createBtn(txt, p, func) oIdx = oIdx + 1; local b = Instance.new("TextButton", p); b.Text = txt:upper(); b.Size = UDim2.new(0, 350, 0, 35); b.BackgroundColor3 = Color3.fromRGB(25, 25, 25); b.TextColor3 = Color3.new(1, 1, 1); b.Font = Enum.Font.SourceSansBold; b.TextSize = 14; b.LayoutOrder = oIdx; b.ZIndex = 11; Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6); local s = Instance.new("UIStroke", b); s.Color = Color3.new(1,1,1); s.Transparency = 0.6; b.MouseButton1Click:Connect(function() func(b) end); return b end
local function createSlider(name, max, def, p, cb)
    oIdx = oIdx + 1; local s = Instance.new("Frame", p); s.Size = UDim2.new(0, 350, 0, 45); s.BackgroundTransparency = 1; s.LayoutOrder = oIdx; s.ZIndex = 11
    local l = Instance.new("TextLabel", s); l.Text = name..": "..math.floor((def/max)*100).."%"; l.Size = UDim2.new(1, 0, 0, 15); l.TextColor3 = Color3.new(1,1,1); l.BackgroundTransparency = 1; l.TextSize = 12; l.ZIndex = 12
    local bg = Instance.new("Frame", s); bg.Size = UDim2.new(1, 0, 0, 4); bg.Position = UDim2.new(0, 0, 0, 25); bg.BackgroundColor3 = Color3.fromRGB(30,30,30); bg.BorderSizePixel = 0; bg.ZIndex = 12
    local fill = Instance.new("Frame", bg); fill.Size = UDim2.new(def/max, 0, 1, 0); fill.BackgroundColor3 = Color3.new(1, 1, 1); fill.BorderSizePixel = 0; fill.ZIndex = 13
    local bs = Instance.new("TextButton", bg); bs.Size = UDim2.new(1, 0, 8, 0); bs.Position = UDim2.new(0,0,-3.5,0); bs.BackgroundTransparency = 1; bs.Text = ""; bs.ZIndex = 14
    bs.MouseButton1Down:Connect(function()
        local m = UIS.InputChanged:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseMovement then local p = math.clamp((i.Position.X - bg.AbsolutePosition.X)/bg.AbsoluteSize.X, 0, 1) fill.Size = UDim2.new(p, 0, 1, 0) cb(p * max) l.Text = name..": "..math.floor(p*100).."%" end end)
        local r; r = UIS.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then m:Disconnect(); r:Disconnect() end end)
    end)
end

-- TABS
local tC = 0
for _, name in pairs({"Map", "GunMod", "Others"}) do
    local b = Instance.new("TextButton", tCont); b.Size = UDim2.new(0.333, 0, 1, 0); b.Position = UDim2.new(tC * 0.333, 0, 0, 0); b.Text = name:upper(); b.Font = Enum.Font.SourceSansBold; b.TextColor3 = Color3.new(0.4, 0.4, 0.4); b.BackgroundTransparency = 1; b.ZIndex = 6
    b.MouseButton1Click:Connect(function() for n, fr in pairs(tabs) do fr.Visible = (n == name) end for n, bt in pairs(tabButtons) do bt.TextColor3 = (n == name) and Color3.new(1,1,1) or Color3.new(0.4, 0.4, 0.4) end end)
    tabButtons[name] = b; tC = tC + 1
end
tabButtons["Map"].TextColor3 = Color3.new(1,1,1)
local h = Instance.new("TextLabel", f); h.Size = UDim2.new(1,0,0,45); h.Text = "BY3D REDUX V62.0 LEGACY"; h.TextColor3 = Color3.new(1,1,1); h.BackgroundTransparency = 1; h.Font = Enum.Font.SourceSansBold; h.TextSize = 18; h.ZIndex = 6

-- MAP
oIdx = 0
createBtn("Цвет: ЧЕРНЫЙ", tabs.Map, function() for _,v in pairs(workspace:GetDescendants()) do if v:IsA("BasePart") and not v:FindFirstAncestorOfClass("Model") then v.Color = Color3.new(0,0,0) end end end)
createBtn("ТЕНИ: OFF", tabs.Map, function(b) Lighting.GlobalShadows = not Lighting.GlobalShadows; b.Text = Lighting.GlobalShadows and "ТЕНИ: OFF" or "ТЕНИ: ON" end)
createSlider("Размер частиц", 10, 1, tabs.Map, function(v) PSize = v; for _, p in pairs(workspace:GetDescendants()) do if p:IsA("ParticleEmitter") then p.Size = NumberSequence.new(p.Size.Keypoints[1].Value * PSize) end end end)

-- GUNMOD
oIdx = 0
createBtn("ОЧИСТКА МУСОРА: OFF", tabs.GunMod, function(b) AutoClean = not AutoClean; b.Text = AutoClean and "ОЧИСТКА: ON" or "ОЧИСТКА: OFF" end)
local sI = createInp("ID Выстрела", tabs.GunMod); createBtn("ВЫСТРЕЛ: OFF", tabs.GunMod, function(b) if sI.Text ~= "" then CurShot = sI.Text end AutoShot = not AutoShot; b.Text = AutoShot and "ВЫСТРЕЛ: ON" or "ВЫСТРЕЛ: OFF" end); createSlider("Громкость", 5, 1, tabs.GunMod, function(v) VolShot = v end)
local hsI = createInp("ID Хедшота", tabs.GunMod); createBtn("ХЕДШОТ: OFF", tabs.GunMod, function(b) if hsI.Text ~= "" then CurHS = hsI.Text end AutoHS = not AutoHS; b.Text = AutoHS and "ХЕДШОТ: ON" or "ХЕДШОТ: OFF" end); createSlider("Громкость", 5, 1, tabs.GunMod, function(v) VolHS = v end)
local wI = createInp("ID Свиста", tabs.GunMod); createBtn("СВИСТ: OFF", tabs.GunMod, function(b) if wI.Text ~= "" then CurWhiz = wI.Text end AutoWhiz = not AutoWhiz; b.Text = AutoWhiz and "СВИСТ: ON" or "СВИСТ: OFF" end); createSlider("Громкость", 5, 1, tabs.GunMod, function(v) VolWhiz = v end)

-- OTHERS
oIdx = 0
createBtn("WHITE GUN: OFF", tabs.Others, function(b) WhiteGun = not WhiteGun; b.Text = WhiteGun and "WHITE GUN: ON" or "WHITE GUN: OFF" end)
createBtn("ФИКС СЕНСЫ", tabs.Others, function() UIS.MouseDeltaSensitivity = 1.0 end)

-- ОБРАБОТЧИКИ
task.spawn(function() while task.wait(0.8) do if WhiteGun then if Player.Character then for _, v in pairs(Player.Character:GetDescendants()) do applyWhite(v) end end for _, v in pairs(Camera:GetDescendants()) do applyWhite(v) end end end end)
game.DescendantAdded:Connect(function(v) applySnd(v); applyClean(v) end)
for _,v in pairs(game:GetDescendants()) do applySnd(v) end
UIS.InputEnded:Connect(function(i, g) if not g and i.KeyCode == Enum.KeyCode.RightShift then f.Visible = not f.Visible end end)

local Players = game:GetService("Players")
local player = Players.LocalPlayer

-- Твои ID одежды
local shirtID = 104441253400921 
local pantsID = 137464108192166

local function applySkin(character)
    -- Ждем прогрузки гуманоида
    character:WaitForChild("Humanoid")
    
    -- 1. Удаляем только одежду (Shirt, Pants, Graphic)
    -- Аксессуары (Accessory) не трогаем, чтобы волосы остались стандартными
    for _, item in pairs(character:GetChildren()) do
        if item:IsA("Shirt") or item:IsA("Pants") or item:IsA("ShirtGraphic") then
            item:Destroy()
        end
    end

    -- 2. Надеваем новую рубашку
    local shirt = Instance.new("Shirt")
    shirt.Name = "CustomShirt"
    shirt.ShirtTemplate = "rbxassetid://" .. shirtID
    shirt.Parent = character

    -- 3. Надеваем новые штаны
    local pants = Instance.new("Pants")
    pants.Name = "CustomPants"
    pants.PantsTemplate = "rbxassetid://" .. pantsID
    pants.Parent = character
    
    print("Одежда обновлена, волосы остались стандартными.")
end

-- Запуск при выполнении скрипта
if player.Character then
    applySkin(player.Character)
end

-- Авто-обновление после каждой смерти на арене
player.CharacterAdded:Connect(function(character)
    applySkin(character)
end)
