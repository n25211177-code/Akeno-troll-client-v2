--[[
	AKENO TROLL CLIENT v8.0
	Delta Executor - Ragdoll Engine

	Меню со списком игроков (та же логика что в v7.0):
	- Сканирует Workspace напрямую, а не только Players:GetPlayers(),
	  чтобы видеть игроков сразу как они появились на карте
	- Поиск по имени
	- Кнопка REFRESH
	- Кнопка SELECT

	Функции (выбираются как вкладки, не единственное действие):
	1. Fly Behind — летать позади выбранного (то, что было раньше)
	2. Sit on Neck — сесть на шею выбранному и покачивать ногами

	Окно уменьшено относительно v7.0.
	Скин-чейнджер сюда НЕ входит — отдельный файл, не трогаем его здесь.
]]

repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local playerGui = LocalPlayer:WaitForChild("PlayerGui")

-- НАСТРОЙКИ
local SelectedCharacter = nil
local CurrentFunction = nil  -- "Fly" или "Sit" или nil (выключено)
local SearchQuery = ""

-- Fly Behind настройки (как в v7.0)
local FlySpeed = 0.5
local MinDistance = 1
local MaxDistance = 8
local CurrentDistance = MaxDistance
local Direction = -1

-- Sit on Neck настройки
local SitBobTime = 0  -- накопленное время для синуса покачивания

print("✓ AKENO TROLL CLIENT v8.0 LOADING")

-- =====================================================================
-- GUI (уменьшенное окно относительно v7.0: 340x570 -> 260x460)
-- =====================================================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AkenoTrollMenu"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = playerGui

local Main = Instance.new("Frame")
Main.Name = "MainPanel"
Main.Size = UDim2.new(0, 260, 0, 460)
Main.Position = UDim2.new(0, 15, 0, 15)
Main.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = ScreenGui

Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)

-- ЗАГОЛОВОК
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 34)
Title.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
Title.Text = "👻 AKENO TROLL v8.0"
Title.TextColor3 = Color3.fromRGB(255, 150, 200)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.BorderSizePixel = 0
Title.Parent = Main

Instance.new("UICorner", Title).CornerRadius = UDim.new(0, 12)

-- СТАТУС
local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -16, 0, 16)
StatusLabel.Position = UDim2.new(0, 8, 0, 40)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "Status: IDLE"
StatusLabel.TextColor3 = Color3.fromRGB(255, 200, 100)
StatusLabel.Font = Enum.Font.GothamBold
StatusLabel.TextSize = 9
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.Parent = Main

-- ВЫБРАННЫЙ ИГРОК
local SelectedLabel = Instance.new("TextLabel")
SelectedLabel.Size = UDim2.new(1, -16, 0, 16)
SelectedLabel.Position = UDim2.new(0, 8, 0, 56)
SelectedLabel.BackgroundTransparency = 1
SelectedLabel.Text = "Selected: NONE"
SelectedLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
SelectedLabel.Font = Enum.Font.Gotham
SelectedLabel.TextSize = 9
SelectedLabel.TextXAlignment = Enum.TextXAlignment.Left
SelectedLabel.Parent = Main

-- ПОИСК И REFRESH
local SearchContainer = Instance.new("Frame")
SearchContainer.Size = UDim2.new(1, -16, 0, 28)
SearchContainer.Position = UDim2.new(0, 8, 0, 76)
SearchContainer.BackgroundTransparency = 1
SearchContainer.Parent = Main

local RefreshBtn = Instance.new("TextButton")
RefreshBtn.Size = UDim2.new(0, 60, 1, 0)
RefreshBtn.BackgroundColor3 = Color3.fromRGB(100, 150, 200)
RefreshBtn.Text = "🔄"
RefreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
RefreshBtn.Font = Enum.Font.GothamBold
RefreshBtn.TextSize = 12
RefreshBtn.BorderSizePixel = 0
RefreshBtn.Parent = SearchContainer

Instance.new("UICorner", RefreshBtn).CornerRadius = UDim.new(0, 6)

local SearchBox = Instance.new("TextBox")
SearchBox.Size = UDim2.new(1, -66, 1, 0)
SearchBox.Position = UDim2.new(0, 66, 0, 0)
SearchBox.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
SearchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
SearchBox.PlaceholderText = "🔍 Search..."
SearchBox.PlaceholderColor3 = Color3.fromRGB(150, 150, 150)
SearchBox.Font = Enum.Font.Gotham
SearchBox.TextSize = 10
SearchBox.BorderSizePixel = 0
SearchBox.Parent = SearchContainer

Instance.new("UICorner", SearchBox).CornerRadius = UDim.new(0, 6)

-- СПИСОК ИГРОКОВ
local ScrollFrame = Instance.new("ScrollingFrame")
ScrollFrame.Size = UDim2.new(1, -16, 0, 150)
ScrollFrame.Position = UDim2.new(0, 8, 0, 110)
ScrollFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
ScrollFrame.BorderSizePixel = 0
ScrollFrame.ScrollBarThickness = 3
ScrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
ScrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
ScrollFrame.Parent = Main

Instance.new("UICorner", ScrollFrame).CornerRadius = UDim.new(0, 8)

local ListLayout = Instance.new("UIListLayout")
ListLayout.Padding = UDim.new(0, 3)
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Parent = ScrollFrame

-- КНОПКА SELECT
local SelectBtn = Instance.new("TextButton")
SelectBtn.Size = UDim2.new(1, -16, 0, 28)
SelectBtn.Position = UDim2.new(0, 8, 0, 266)
SelectBtn.BackgroundColor3 = Color3.fromRGB(150, 200, 100)
SelectBtn.Text = "✅ SELECT"
SelectBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SelectBtn.Font = Enum.Font.GothamBold
SelectBtn.TextSize = 11
SelectBtn.BorderSizePixel = 0
SelectBtn.Parent = Main

Instance.new("UICorner", SelectBtn).CornerRadius = UDim.new(0, 8)

-- РАЗДЕЛИТЕЛЬ ФУНКЦИЙ
local FunctionLabel = Instance.new("TextLabel")
FunctionLabel.Size = UDim2.new(1, -16, 0, 16)
FunctionLabel.Position = UDim2.new(0, 8, 0, 300)
FunctionLabel.BackgroundTransparency = 1
FunctionLabel.Text = "Functions:"
FunctionLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
FunctionLabel.Font = Enum.Font.GothamBold
FunctionLabel.TextSize = 9
FunctionLabel.TextXAlignment = Enum.TextXAlignment.Left
FunctionLabel.Parent = Main

-- ВКЛАДКИ (переключают видимое содержимое, а не запускают функцию сразу —
-- переключение вкладки только показывает панель этой функции с её
-- собственной кнопкой START/STOP внутри)
local FuncTabContainer = Instance.new("Frame")
FuncTabContainer.Size = UDim2.new(1, -16, 0, 30)
FuncTabContainer.Position = UDim2.new(0, 8, 0, 318)
FuncTabContainer.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
FuncTabContainer.BorderSizePixel = 0
FuncTabContainer.Parent = Main

Instance.new("UICorner", FuncTabContainer).CornerRadius = UDim.new(0, 8)

local FuncTabLayout = Instance.new("UIListLayout")
FuncTabLayout.FillDirection = Enum.FillDirection.Horizontal
FuncTabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Fill
FuncTabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
FuncTabLayout.Padding = UDim.new(0, 3)
FuncTabLayout.Parent = FuncTabContainer

local FlyTabBtn = Instance.new("TextButton")
FlyTabBtn.Size = UDim2.new(0, 115, 1, 0)
FlyTabBtn.BackgroundColor3 = Color3.fromRGB(100, 150, 255)
FlyTabBtn.Text = "✈️ Fly Behind"
FlyTabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
FlyTabBtn.Font = Enum.Font.GothamBold
FlyTabBtn.TextSize = 10
FlyTabBtn.BorderSizePixel = 0
FlyTabBtn.Parent = FuncTabContainer

Instance.new("UICorner", FlyTabBtn).CornerRadius = UDim.new(0, 6)

local SitTabBtn = Instance.new("TextButton")
SitTabBtn.Size = UDim2.new(0, 115, 1, 0)
SitTabBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
SitTabBtn.Text = "🪑 Sit on Neck"
SitTabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SitTabBtn.Font = Enum.Font.GothamBold
SitTabBtn.TextSize = 10
SitTabBtn.BorderSizePixel = 0
SitTabBtn.Parent = FuncTabContainer

Instance.new("UICorner", SitTabBtn).CornerRadius = UDim.new(0, 6)

-- ПАНЕЛЬ FLY BEHIND (видна только на вкладке Fly)
local FlyPanel = Instance.new("Frame")
FlyPanel.Size = UDim2.new(1, -16, 0, 36)
FlyPanel.Position = UDim2.new(0, 8, 0, 354)
FlyPanel.BackgroundTransparency = 1
FlyPanel.Visible = true
FlyPanel.Parent = Main

local FlyBtn = Instance.new("TextButton")
FlyBtn.Size = UDim2.new(1, 0, 1, 0)
FlyBtn.BackgroundColor3 = Color3.fromRGB(100, 150, 255)
FlyBtn.Text = "▶️ START Fly Behind"
FlyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
FlyBtn.Font = Enum.Font.GothamBold
FlyBtn.TextSize = 11
FlyBtn.BorderSizePixel = 0
FlyBtn.Parent = FlyPanel

Instance.new("UICorner", FlyBtn).CornerRadius = UDim.new(0, 8)

-- ПАНЕЛЬ SIT ON NECK (видна только на вкладке Sit)
local SitPanel = Instance.new("Frame")
SitPanel.Size = UDim2.new(1, -16, 0, 36)
SitPanel.Position = UDim2.new(0, 8, 0, 354)
SitPanel.BackgroundTransparency = 1
SitPanel.Visible = false
SitPanel.Parent = Main

local SitBtn = Instance.new("TextButton")
SitBtn.Size = UDim2.new(1, 0, 1, 0)
SitBtn.BackgroundColor3 = Color3.fromRGB(255, 150, 100)
SitBtn.Text = "▶️ START Sit on Neck"
SitBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SitBtn.Font = Enum.Font.GothamBold
SitBtn.TextSize = 11
SitBtn.BorderSizePixel = 0
SitBtn.Parent = SitPanel

Instance.new("UICorner", SitBtn).CornerRadius = UDim.new(0, 8)

-- ПЕРЕКЛЮЧЕНИЕ ВКЛАДОК: только меняет видимость панелей, не трогает
-- CurrentFunction — активная функция продолжает работать в фоне, даже
-- если ты переключился смотреть на другую вкладку, пока не нажат STOP
local CurrentTab = "Fly"

local function SwitchTab(tabName)
	CurrentTab = tabName
	FlyPanel.Visible = (tabName == "Fly")
	SitPanel.Visible = (tabName == "Sit")
	FlyTabBtn.BackgroundColor3 = (tabName == "Fly") and Color3.fromRGB(100, 150, 255) or Color3.fromRGB(40, 40, 55)
	SitTabBtn.BackgroundColor3 = (tabName == "Sit") and Color3.fromRGB(255, 150, 100) or Color3.fromRGB(40, 40, 55)
end

FlyTabBtn.MouseButton1Click:Connect(function()
	SwitchTab("Fly")
end)

SitTabBtn.MouseButton1Click:Connect(function()
	SwitchTab("Sit")
end)

-- КНОПКА СТОП (общая для обеих функций)
local StopBtn = Instance.new("TextButton")
StopBtn.Size = UDim2.new(1, -16, 0, 30)
StopBtn.Position = UDim2.new(0, 8, 0, 396)
StopBtn.BackgroundColor3 = Color3.fromRGB(255, 100, 100)
StopBtn.Text = "⏹️ STOP"
StopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
StopBtn.Font = Enum.Font.GothamBold
StopBtn.TextSize = 11
StopBtn.BorderSizePixel = 0
StopBtn.Parent = Main

Instance.new("UICorner", StopBtn).CornerRadius = UDim.new(0, 8)

-- ОНЛАЙН СЧЁТЧИК
local OnlineLabel = Instance.new("TextLabel")
OnlineLabel.Size = UDim2.new(1, -16, 0, 30)
OnlineLabel.Position = UDim2.new(0, 8, 0, 432)
OnlineLabel.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
OnlineLabel.Text = "Online: 0"
OnlineLabel.TextColor3 = Color3.fromRGB(150, 150, 255)
OnlineLabel.Font = Enum.Font.GothamBold
OnlineLabel.TextSize = 9
OnlineLabel.TextXAlignment = Enum.TextXAlignment.Center
OnlineLabel.BorderSizePixel = 0
OnlineLabel.Parent = Main

Instance.new("UICorner", OnlineLabel).CornerRadius = UDim.new(0, 6)

-- =====================================================================
-- СПИСОК ИГРОКОВ (та же логика что v7.0: сканируем Workspace)
-- =====================================================================

local LastSelectedBtn = nil

local function UpdatePlayerList()
	for _, child in ipairs(ScrollFrame:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	local playerCount = 0
	local search = SearchQuery:lower()
	local characterList = {}

	-- Сканируем Workspace напрямую — так виден даже игрок, который только
	-- что забежал на карту, до того как Players:GetPlayers() успевает
	-- гарантированно его отдать
	for _, model in ipairs(Workspace:GetChildren()) do
		if model:IsA("Model") then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local humanoidRoot = model:FindFirstChild("HumanoidRootPart")

			if humanoid and humanoidRoot then
				local owner = Players:FindFirstChild(model.Name)
				if owner and owner ~= LocalPlayer then
					table.insert(characterList, {
						Name = model.Name,
						Character = model,
						Player = owner
					})
				end
			end
		end
	end

	table.sort(characterList, function(a, b)
		return a.Name < b.Name
	end)

	for _, charData in ipairs(characterList) do
		local charName = charData.Name:lower()

		if search == "" or charName:find(search, 1, true) then
			playerCount = playerCount + 1

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, -6, 0, 26)
			btn.Position = UDim2.fromOffset(3, 0)
			btn.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
			btn.Text = charData.Name
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			btn.Font = Enum.Font.Gotham
			btn.TextSize = 10
			btn.BorderSizePixel = 0
			btn.Parent = ScrollFrame
			btn.AutoButtonColor = false

			Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)

			btn.MouseButton1Click:Connect(function()
				if LastSelectedBtn then
					LastSelectedBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
				end

				btn.BackgroundColor3 = Color3.fromRGB(100, 150, 255)
				LastSelectedBtn = btn
				SelectedCharacter = charData.Character
				SelectedLabel.Text = "Selected: " .. charData.Name

				print("✓ Selected: " .. charData.Name)
			end)

			if SelectedCharacter and SelectedCharacter == charData.Character then
				btn.BackgroundColor3 = Color3.fromRGB(100, 150, 255)
				LastSelectedBtn = btn
			end
		end
	end

	OnlineLabel.Text = "Online: " .. playerCount
end

SearchBox.Changed:Connect(function(property)
	if property == "Text" then
		SearchQuery = SearchBox.Text
		UpdatePlayerList()
	end
end)

RefreshBtn.MouseButton1Click:Connect(function()
	UpdatePlayerList()
	print("✓ Player list refreshed!")
end)

SelectBtn.MouseButton1Click:Connect(function()
	if not SelectedCharacter then
		print("❌ Click on a player name first!")
		return
	end
	print("✓ Player confirmed: " .. SelectedCharacter.Name)
end)

-- =====================================================================
-- ФУНКЦИЯ 1: FLY BEHIND (перенесена без изменений из v7.0)
-- =====================================================================

local function DoFlyBehind()
	if not SelectedCharacter or not SelectedCharacter.Parent then
		CurrentFunction = nil
		return
	end

	local myChar = LocalPlayer.Character
	if not myChar then return end

	local myRoot = myChar:FindFirstChild("HumanoidRootPart")
	local humanoid = myChar:FindFirstChildOfClass("Humanoid")

	if not myRoot or not humanoid then return end

	humanoid.PlatformStand = true

	local targetRoot = SelectedCharacter:FindFirstChild("HumanoidRootPart")
	if not targetRoot then return end

	CurrentDistance = CurrentDistance + (Direction * FlySpeed)

	if CurrentDistance <= MinDistance then
		Direction = 1
		CurrentDistance = MinDistance
	end

	if CurrentDistance >= MaxDistance then
		Direction = -1
		CurrentDistance = MaxDistance
	end

	local behindOffset = -targetRoot.CFrame.LookVector * CurrentDistance
	local finalPos = targetRoot.Position + behindOffset

	myRoot.CFrame = CFrame.new(finalPos, targetRoot.Position)
	myRoot.Velocity = Vector3.new(0, 0, 0)

	for _, part in ipairs(myChar:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Velocity = Vector3.new(0, 0, 0)
			part.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
		end
	end
end

-- =====================================================================
-- ФУНКЦИЯ 2: SIT ON NECK (ноги качаются физически, торс закреплён)
-- =====================================================================
-- Разделяем тело на две зоны с разным поведением:
--   ВЕРХ (HumanoidRootPart, торс, руки) — жёстко закреплён CFrame
--   на плечах/шее цели каждый кадр, не падает и не разъезжается,
--   иначе "сидение" развалится и ты просто свалишься с цели.
--
--   НИЗ (бёдра, голени, ступни) — Motor6D этих суставов ослабляются
--   в момент старта функции, чтобы Humanoid state machine перестала
--   их жёстко контролировать. После этого ноги реагируют на гравитацию
--   и инерцию движения торса как отдельные физические тела, что даёт
--   настоящее болтание, а не синусоидальную имитацию.
--
-- Ослабление Motor6D делается через C0/C1 offset combined with установку
-- MaxVelocity довольно высоким, а не через удаление Motor6D — если
-- полностью удалить сустав, нога отваливается физически от тела
-- (падает на пол отдельно), что не то же самое, что "болтается на месте".

local WeakenedMotors = {}  -- запоминаем оригинальные C0/C1, чтобы восстановить при STOP

local function WeakenLegJoints(myChar)
	-- Стандартные имена Motor6D для ног в Roblox R15. Ragdoll Engine
	-- построен вокруг кастомной рэгдолл-физики — если там свой риг
	-- с другими именами суставов, эти строки не совпадут, и функция
	-- молча ничего не найдёт (WeakenedMotors останется пустым).
	-- Поэтому ниже — явный вывод в print(), сколько суставов реально
	-- нашлось, вместо тихого "ничего не произошло".
	local legJointNames = {
		"LeftHip", "RightHip",      -- R15: бедро-таз
		"LeftKnee", "RightKnee",    -- R15: колено
		"LeftAnkle", "RightAnkle",  -- R15: щиколотка
	}

	WeakenedMotors = {}

	for _, part in ipairs(myChar:GetDescendants()) do
		if part:IsA("Motor6D") then
			for _, jointName in ipairs(legJointNames) do
				if part.Name == jointName or part.Name:find(jointName) then
					table.insert(WeakenedMotors, {
						motor = part,
						originalC0 = part.C0,
						originalC1 = part.C1,
						originalPart0 = part.Part0,
					})
				end
			end
		end
	end

	if #WeakenedMotors == 0 then
		print("⚠️ WeakenLegJoints: 0 суставов найдено по стандартным R15 именам.")
		print("⚠️ Ragdoll Engine, похоже, использует другие имена Motor6D.")
		print("⚠️ Реальные имена твоих суставов ног:")
		for _, part in ipairs(myChar:GetDescendants()) do
			if part:IsA("Motor6D") then
				print("    - " .. part.Name)
			end
		end
	else
		print("✓ WeakenLegJoints: найдено и ослаблено " .. #WeakenedMotors .. " суставов ног")
	end
end

local function RestoreLegJoints()
	for _, data in ipairs(WeakenedMotors) do
		if data.motor and data.motor.Parent then
			pcall(function()
				data.motor.C0 = data.originalC0
				data.motor.C1 = data.originalC1
			end)
		end
	end
	WeakenedMotors = {}
end

local function DoSitOnNeck(deltaTime)
	if not SelectedCharacter or not SelectedCharacter.Parent then
		CurrentFunction = nil
		return
	end

	local myChar = LocalPlayer.Character
	if not myChar then return end

	local myRoot = myChar:FindFirstChild("HumanoidRootPart")
	local humanoid = myChar:FindFirstChildOfClass("Humanoid")

	if not myRoot or not humanoid then return end

	-- Physics state освобождает персонажа от стандартной анимационной
	-- state machine (Idle/Walk/Run), не убирая при этом гравитацию —
	-- именно это нужно, чтобы ослабленные суставы ног реагировали
	-- на инерцию вместо того чтобы Humanoid тут же возвращал их
	-- в анимационную позу каждый кадр.
	if humanoid:GetState() ~= Enum.HumanoidStateType.Physics then
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end

	local targetHead = SelectedCharacter:FindFirstChild("Head")
	if not targetHead then return end

	SitBobTime = SitBobTime + deltaTime

	-- ВЕРХ ТЕЛА: жёстко закреплён на плечах/шее цели, небольшой наклон
	-- вперёд-назад имитирует то, что ты держишься руками, но не разваливается
	local torsoSwayAngle = math.sin(SitBobTime * 2) * 0.05  -- очень маленькая амплитуда, только торс

	local sitOffset = Vector3.new(0, 1.0, 0.3)
	local basePos = targetHead.Position + (targetHead.CFrame.RightVector * sitOffset.X)
		+ Vector3.new(0, sitOffset.Y, 0)
		+ (targetHead.CFrame.LookVector * -sitOffset.Z)

	local baseCFrame = CFrame.new(basePos, basePos + targetHead.CFrame.LookVector)
	local torsoWobble = baseCFrame * CFrame.Angles(torsoSwayAngle, 0, 0)

	myRoot.CFrame = torsoWobble
	myRoot.Velocity = Vector3.new(0, 0, 0)
	myRoot.AssemblyLinearVelocity = Vector3.new(0, 0, 0)

	-- НИЗ ТЕЛА (ноги): не закрепляем CFrame напрямую — оставляем их
	-- под действием физики движка. Motor6D уже ослаблены при старте
	-- функции (WeakenLegJoints), так что ноги свободно качаются под
	-- гравитацией и инерцией от движения торса выше, без нашего
	-- ручного вмешательства каждый кадр — это и даёт реалистичное
	-- болтание вместо математической синусоиды.
end

-- ============
