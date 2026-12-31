-- ===== Gman Hub (Full Ultimate Final - ESP Enemy + ESP Players + ESP Items + J + VaisHub Auto Collect Items Individual + Drives A-E + Fixed Auto Vote + R Spam with Z Toggle) =====
getgenv().SecureMode = true

local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer

local Window = Rayfield:CreateWindow({
    Name = "Gman Hub (STBB)",
    LoadingTitle = "Loading...",
    LoadingSubtitle = "by Gman",
    Theme = "AmberGlow",
    ToggleUIKeybind = "K"
})

-- ===== VARIABLES =====
local espEnabled = false
local playerEspEnabled = false
local itemEspEnabled = false
local autoTPEnabled = false
local speedEnabled = false
local speedValue = 16
local flyEnabled = false
local flySpeed = 50
local flyMovers = {}

-- JUMP VARIABLES
local infJumpEnabled = false
local jumpPowerEnabled = false
local jumpPowerValue = 50

-- TP VARIABLES
local currentTarget = nil

-- GOD MODE
local autoResetEnabled = false
local resetPercent = 80

-- AUTO PLAY & VOTE
local autoReadyEnabled = false
local autoVoteEnabled = false
local selectedVoteMode = "Normal"
local cachedZone = nil

-- AUTO CLICK
local autoClickEnabled = false
local clickDelay = 0.1

-- ===== R SPAM MACRO =====
local rSpamEnabled = false
local rSpamDelay = 0.001
local rSpamToggle = nil -- ссылка на тумблер Rayfield

-- ===== ИЗ VAISHUB: AUTO COLLECT ITEMS (ИНДИВИДУАЛЬНЫЕ ТУМБЛЕРЫ) =====
local autoCollectItemsTurn = false
local isCollectingItemsBusy = false
local itemCooldowns = {}

local collectableItemsList = {
	{ name = "Secret Agent Masterkey", path = {"DroppedItems", "Secret Agent Masterkey"}, enabled = false },
	{ name = "Defensive Masterkey", path = {"DroppedItems", "Defensive Masterkey"}, enabled = false },
	{ name = "Weapons Masterkey", path = {"DroppedItems", "Weapons Masterkey"}, enabled = false },
	{ name = "WeirdTransmitter", path = {"DroppedItems", "WeirdTransmitter"}, enabled = false },
	{ name = "Clock Spider", path = {"Clock Spider"}, enabled = false },
	{ name = "Drive #A", path = {"Drive #A"}, enabled = false },
	{ name = "Drive #B", path = {"Drive #B"}, enabled = false },
	{ name = "Drive #C", path = {"Drive #C"}, enabled = false },
	{ name = "Drive #D", path = {"Drive #D"}, enabled = false },
	{ name = "Drive #E", path = {"Drive #E"}, enabled = false },
	{ name = "X18 Core", path = {"X18 Core"}, enabled = false },
	{ name = "Green Core Energy", path = {"Green Core Energy"}, enabled = false },
	{ name = "Energy Core Base", path = {"Energy Core Base"}, enabled = false },
}

-- ===== ИЗ VAISHUB: IsEnemy =====
local IsEnemyFunc = nil
task.spawn(function()
    pcall(function()
        local FactionShared = require(ReplicatedStorage:WaitForChild("FactionShared", 10))
        if FactionShared and FactionShared.IsEnemy then
            IsEnemyFunc = FactionShared.IsEnemy
        end
    end)
end)

-- ===== ИЗ VAISHUB: АНТИ-АФК =====
pcall(function()
    if getconnections then
        for _, v in pairs(getconnections(LocalPlayer.Idled)) do 
            v:Disable() 
        end
    end
end)

task.spawn(function()
    while task.wait(25) do
        pcall(function()
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local cam = workspace.CurrentCamera
            VirtualUser:MouseMoveEvent(Vector2.new(200, 200), cam.CFrame)
            if hrp then
                local oldCF = hrp.CFrame
                hrp.CFrame = oldCF * CFrame.new(0.1, 0, 0.1)
                task.wait(0.1)
                hrp.CFrame = oldCF
            end
            VirtualUser:Button1Down(Vector2.new(0,0), cam.CFrame)
            task.wait(0.1)
            VirtualUser:Button1Up(Vector2.new(0,0), cam.CFrame)
        end)
    end
end)

-- ===== UTILS =====
local function cleanFlyMovers()
    if flyMovers.bv then flyMovers.bv:Destroy() end
    if flyMovers.bg then flyMovers.bg:Destroy() end
    flyMovers = {}
    if LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.PlatformStand = false
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            hum.WalkSpeed = speedEnabled and speedValue or 16
        end
    end
end

-- ===== VAISHUB AUTO COLLECT ITEMS: ФУНКЦИИ =====
local function resolveItemByPath(pathTbl)
	local cur = workspace
	for _, seg in ipairs(pathTbl) do
		if not cur then return nil end
		cur = cur:FindFirstChild(seg)
	end
	return cur
end

local function getItemBasePart(obj)
	if not obj or not obj.Parent then return nil end
	if obj:IsA("BasePart") then return obj end
	if obj:IsA("Model") then
		return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
	end
	return obj:FindFirstChildWhichIsA("BasePart", true)
end

local function findEnabledItemsInWorkspace()
	local found = {}
	local now = os.clock()
	local dropped = workspace:FindFirstChild("DroppedItems")
	for _, entry in ipairs(collectableItemsList) do
		if entry.enabled then
			local obj = resolveItemByPath(entry.path)
			if not obj and dropped then
				obj = dropped:FindFirstChild(entry.name)
			end
			if not obj then
				obj = workspace:FindFirstChild(entry.name)
			end
			local part = getItemBasePart(obj)
			if obj and part and (itemCooldowns[obj] or 0) <= now then
				table.insert(found, { entry = entry, obj = obj, part = part })
			end
		end
	end
	return found
end

local function findItemsInWorkspaceForESP()
	local found = {}
	local dropped = workspace:FindFirstChild("DroppedItems")
	for _, entry in ipairs(collectableItemsList) do
		local obj = resolveItemByPath(entry.path)
		if not obj and dropped then
			obj = dropped:FindFirstChild(entry.name)
		end
		if not obj then
			obj = workspace:FindFirstChild(entry.name)
		end
		if obj then
			table.insert(found, obj)
		end
	end
	return found
end

local function getCollectRemotes()
	local list = {}
	pcall(function()
		for _, desc in ipairs(ReplicatedStorage:GetDescendants()) do
			if desc:IsA("RemoteEvent") then
				local n = desc.Name:lower()
				if n:find("collect") or n:find("pickup") or n:find("item") or n:find("claim") then
					table.insert(list, desc)
				end
			end
		end
	end)
	return list
end

local function tryServerCollect(obj)
	local remotes = getCollectRemotes()
	for _, desc in ipairs(remotes) do
		if desc and desc.Parent then
			pcall(function() desc:FireServer(obj) end)
			pcall(function() desc:FireServer(obj.Name) end)
		end
	end
end

local function triggerItemInteract(obj)
	tryServerCollect(obj)
	local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		pcall(function()
			if type(fireproximityprompt) == "function" then
				fireproximityprompt(prompt)
			else
				prompt:InputHoldBegin()
				task.wait(0.05)
				prompt:InputHoldEnd()
			end
		end)
	else
		pcall(function()
			VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
			task.wait(0.03)
			VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
		end)
	end
end

-- ===== GOD MODE LOOP =====
RunService.Heartbeat:Connect(function()
    if autoResetEnabled and LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            local threshold = hum.MaxHealth * (resetPercent / 100)
            if hum.Health <= threshold then
                pcall(function() LocalPlayer.Character:BreakJoints() end)
            end
        end
    end
end)

-- ===== FLY LOOP (ФИКС ПОСЛЕ СМЕРТИ) =====
RunService.RenderStepped:Connect(function()
    if flyEnabled and LocalPlayer.Character then
        local hrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

        if hrp and hum and hum.Health > 0 then
            if not flyMovers.bv or not flyMovers.bv.Parent then
                pcall(function() hrp:SetNetworkOwner(LocalPlayer) end)
                for _, v in pairs(LocalPlayer.Character:GetDescendants()) do
                    if v:IsA("BasePart") and v.Anchored then
                        pcall(function() v.Anchored = false end)
                    end
                end

                local bv = Instance.new("BodyVelocity")
                bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
                bv.Parent = hrp
                local bg = Instance.new("BodyGyro")
                bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
                bg.P = 10000; bg.D = 500
                bg.Parent = hrp

                flyMovers.bv = bv
                flyMovers.bg = bg
            end

            hum.PlatformStand = true

            local cam = Workspace.CurrentCamera
            local moveDir = Vector3.new(0, 0, 0)
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir = moveDir + cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir = moveDir - cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir = moveDir - cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir = moveDir + cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir = moveDir + Vector3.new(0, 1, 0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then moveDir = moveDir - Vector3.new(0, 1, 0) end

            if moveDir.Magnitude > 0 then
                moveDir = moveDir.Unit
                flyMovers.bv.Velocity = moveDir * flySpeed
            else
                flyMovers.bv.Velocity = Vector3.new(0,0,0)
            end
            flyMovers.bg.CFrame = cam.CFrame

        else
            flyMovers = {}
        end
    end
end)

-- ===== SPEED & JUMP POWER LOOP =====
RunService.Heartbeat:Connect(function()
    if LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            if speedEnabled and not flyEnabled then
                if hum.WalkSpeed ~= speedValue then hum.WalkSpeed = speedValue end
            end
            if jumpPowerEnabled then
                hum.UseJumpPower = true
                if hum.JumpPower ~= jumpPowerValue then hum.JumpPower = jumpPowerValue end
            end
        end
    end
end)

-- ===== INFINITE JUMP =====
UserInputService.JumpRequest:Connect(function()
    if infJumpEnabled and LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
        end
    end
end)

-- ===== ESP LOOP (ENEMY) =====
task.spawn(function()
    while task.wait(0.5) do
        if espEnabled then
            local living = workspace:FindFirstChild("Living")
            if living then
                for _, m in ipairs(living:GetChildren()) do
                    if m:FindFirstChild("Humanoid") and m.Humanoid.Health > 0 and m:FindFirstChild("AI") then
                        local isEnemy = true
                        if IsEnemyFunc then
                            local succ, res = pcall(IsEnemyFunc, m)
                            if succ then isEnemy = res end
                        end

                        if isEnemy then
                            if not m:FindFirstChild("GmanESP") then
                                local hl = Instance.new("Highlight")
                                hl.Name = "GmanESP"
                                hl.Adornee = m
                                hl.FillColor = Color3.fromRGB(255, 0, 0)
                                hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                                hl.FillTransparency = 0.5
                                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                                hl.Parent = m
                            end
                        end
                    end
                end
            end
        else
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj.Name == "GmanESP" then
                    obj:Destroy()
                end
            end
        end
    end
end)

-- ===== ESP LOOP (PLAYERS) =====
local function clearPlayerESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local hl = plr.Character:FindFirstChild("GmanPlayerESP")
            if hl then hl:Destroy() end
            for _, desc in ipairs(plr.Character:GetDescendants()) do
                if desc.Name == "GmanPlayerESP" then desc:Destroy() end
            end
        end
    end
end

local function refreshPlayerESP()
    if not playerEspEnabled then
        clearPlayerESP()
        return
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local char = plr.Character
            if char then
                local hum = char:FindFirstChild("Humanoid")
                if hum and hum.Health > 0 then
                    if not char:FindFirstChild("GmanPlayerESP") then
                        local hl = Instance.new("Highlight")
                        hl.Name = "GmanPlayerESP"
                        hl.Adornee = char
                        hl.FillColor = Color3.fromRGB(0, 255, 220)
                        hl.OutlineColor = Color3.fromRGB(0, 255, 220)
                        hl.FillTransparency = 0.5
                        hl.OutlineTransparency = 0
                        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        hl.Parent = char
                    end
                else
                    local old = char:FindFirstChild("GmanPlayerESP")
                    if old then old:Destroy() end
                end
            end
        end
    end
end

task.spawn(function()
    while task.wait(0.5) do
        if playerEspEnabled then
            refreshPlayerESP()
        else
            clearPlayerESP()
        end
    end
end)

-- ===== ESP LOOP (ITEMS) =====
local function clearItemESP()
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj.Name == "GmanItemESP" then
            obj:Destroy()
        end
    end
end

local function refreshItemESP()
    if not itemEspEnabled then
        clearItemESP()
        return
    end

    local items = findItemsInWorkspaceForESP()
    local activeSet = {}
    for _, obj in ipairs(items) do
        activeSet[obj] = true
        if not obj:FindFirstChild("GmanItemESP") then
            local hl = Instance.new("Highlight")
            hl.Name = "GmanItemESP"
            hl.Adornee = obj
            hl.FillColor = Color3.fromRGB(255, 200, 0)
            hl.OutlineColor = Color3.fromRGB(255, 255, 255)
            hl.FillTransparency = 0.5
            hl.OutlineTransparency = 0
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Parent = obj
        end
    end

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj.Name == "GmanItemESP" then
            local parent = obj.Parent
            if not activeSet[parent] then
                obj:Destroy()
            end
        end
    end
end

task.spawn(function()
    while task.wait(0.5) do
        if itemEspEnabled then
            refreshItemESP()
        else
            clearItemESP()
        end
    end
end)

-- ===== VAISHUB ТП (ДЕРЖИТ ЦЕЛЬ ДО СМЕРТИ) =====
RunService.Heartbeat:Connect(function()
    if not autoTPEnabled then
        currentTarget = nil
        return
    end

    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")

    if not (hrp and hum and hum.Health > 0) then return end

    if currentTarget and currentTarget.Parent and currentTarget:FindFirstChild("Humanoid") and currentTarget.Humanoid.Health > 0 then
        if currentTarget:FindFirstChild("HumanoidRootPart") then
            LocalPlayer.Character.HumanoidRootPart.CFrame = currentTarget.HumanoidRootPart.CFrame * CFrame.new(0, 0, 2)
        end
        return
    end

    currentTarget = nil
    local liv = workspace:FindFirstChild("Living")
    if liv then 
        for _, m in pairs(liv:GetChildren()) do 
            if m:FindFirstChild("Humanoid") and m.Humanoid.Health > 0 and m:FindFirstChild("AI") then 
                local isEnemy = true
                if IsEnemyFunc then
                    local succ, res = pcall(IsEnemyFunc, m)
                    if succ then isEnemy = res end
                end

                if isEnemy then
                    currentTarget = m 
                    break 
                end
            end 
        end 
    end

    if currentTarget and currentTarget:FindFirstChild("HumanoidRootPart") then 
        LocalPlayer.Character.HumanoidRootPart.CFrame = currentTarget.HumanoidRootPart.CFrame * CFrame.new(0, 0, 2) 
    end
end)

-- ===== AUTO READY =====
task.spawn(function()
    while task.wait(2) do
        if autoReadyEnabled and (not cachedZone or not cachedZone:IsDescendantOf(workspace)) then
            cachedZone = nil
            for _, v in pairs(workspace:GetDescendants()) do
                if v:IsA("BasePart") and (string.find(string.lower(v.Name), "ready") or string.find(string.lower(v.Name), "zone")) then
                    cachedZone = v; break
                end
            end
        end
    end
end)

task.spawn(function()
    while task.wait(0.3) do
        if autoReadyEnabled and cachedZone and cachedZone:IsDescendantOf(workspace) then
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (cachedZone.Position - hrp.Position).Magnitude <= 150 then
                task.wait(5)
                if autoReadyEnabled and cachedZone and cachedZone:IsDescendantOf(workspace) then
                    local currentHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    if currentHrp then
                        local angle = math.random() * math.pi * 2
                        currentHrp.CFrame = CFrame.new(cachedZone.Position + Vector3.new(math.cos(angle)*3, 3, math.sin(angle)*3))
                        task.wait(4)
                    end
                end
            end
        end
    end
end)

-- ===== AUTO VOTE (ИСПРАВЛЕНО ПО VAISHUB) =====
task.spawn(function()
    while task.wait(0.25) do
        if autoVoteEnabled and selectedVoteMode ~= "" then
            pcall(function()
                local play = LocalPlayer.PlayerGui:FindFirstChild("Play")
                if play then
                    local voteScreen = play:FindFirstChild("VoteScreen")
                    if voteScreen and voteScreen.Visible then
                        local event = ReplicatedStorage:FindFirstChild("Vote")
                        if event then
                            event:FireServer(selectedVoteMode)
                        end

                        for _, obj in ipairs(voteScreen:GetDescendants()) do
                            if obj:IsA("TextLabel") and string.find(string.lower(obj.Text), string.lower(selectedVoteMode)) then
                                local parent = obj.Parent
                                if parent and (parent:IsA("ImageButton") or parent:IsA("TextButton") or parent:IsA("ImageLabel")) then
                                    local clickable = parent
                                    if parent:IsA("ImageLabel") then
                                        local btn = parent:FindFirstChildWhichIsA("TextButton") or parent:FindFirstChildWhichIsA("ImageButton")
                                        if btn then clickable = btn end
                                    end
                                    if clickable then
                                        if firesignal then pcall(function() firesignal(clickable.MouseButton1Click) end) end
                                        if clickable.Activate then pcall(function() clickable:Activate() end) end
                                    end
                                end
                            end
                        end
                    end
                end
            end)
        end
    end
end)

-- ===== ТАПАЛКА POLY HUB =====
task.spawn(function()
    while task.wait(clickDelay) do
        if autoClickEnabled then
            pcall(function()
                VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
                task.wait(0.01)
                VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
            end)
        end
    end
end)

-- ===== VAISHUB AUTO COLLECT ITEMS: ЦИКЛ (ТОЛЬКО ВКЛЮЧЁННЫЕ ПРЕДМЕТЫ) =====
task.spawn(function()
    while task.wait(0.2) do
        if not autoCollectItemsTurn then
            isCollectingItemsBusy = false
            continue
        end

        local c = LocalPlayer.Character
        local hrp = c and c:FindFirstChild("HumanoidRootPart")
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum or hum.Health <= 0 then
            isCollectingItemsBusy = false
            continue
        end

        local targets = findEnabledItemsInWorkspace()
        if #targets == 0 then
            isCollectingItemsBusy = false
            continue
        end

        isCollectingItemsBusy = true

        for _, itemData in ipairs(targets) do
            if not autoCollectItemsTurn then break end
            if itemData.obj and itemData.obj.Parent and itemData.part and itemData.part.Parent then
                pcall(function()
                    hrp.CFrame = itemData.part.CFrame * CFrame.new(0, 0, 2)
                    local cam = workspace.CurrentCamera
                    if cam then
                        cam.CameraType = Enum.CameraType.Scriptable
                        local camPos = hrp.Position + Vector3.new(0, 14, 0.1)
                        cam.CFrame = CFrame.lookAt(camPos, hrp.Position)
                    end
                end)
                triggerItemInteract(itemData.obj)
                itemCooldowns[itemData.obj] = os.clock() + 1.2
                task.wait(0.18)
            end
        end

        local remaining = findEnabledItemsInWorkspace()
        if #remaining == 0 then
            isCollectingItemsBusy = false
            pcall(function()
                local cam = workspace.CurrentCamera
                if cam then
                    cam.CameraType = Enum.CameraType.Custom
                end
            end)
        end
    end
end)

-- ===== R SPAM LOOP =====
task.spawn(function()
    while task.wait(rSpamDelay) do
        if rSpamEnabled then
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.R, false, game)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.R, false, game)
            end)
        end
    end
end)

-- ===== Z TOGGLE ДЛЯ R SPAM (БЕЗ КОНСОЛИ) =====
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.Z then
        rSpamEnabled = not rSpamEnabled
        if rSpamToggle and rSpamToggle.Set then
            rSpamToggle:Set(rSpamEnabled)
        end
    end
end)

-- ===== TABS =====
local TPTab = Window:CreateTab("Teleport")
TPTab:CreateSection("VaisHub Auto Farm")
TPTab:CreateToggle({ Name = "Enable Auto TP", Callback = function(state) autoTPEnabled = state end })

local MoveTab = Window:CreateTab("Movement")
MoveTab:CreateSection("Speed")
MoveTab:CreateSlider({ Name = "Speed", Range = {16, 400}, Increment = 1, CurrentValue = 16, Callback = function(v) speedValue = v end })
MoveTab:CreateToggle({ Name = "Enable Speed", Callback = function(state) speedEnabled = state; if not state and LocalPlayer.Character then LocalPlayer.Character:FindFirstChildOfClass("Humanoid").WalkSpeed = 16 end end })

MoveTab:CreateSection("Jump")
MoveTab:CreateToggle({ Name = "Enable Jump Power", Callback = function(state) jumpPowerEnabled = state end })
MoveTab:CreateSlider({ Name = "Jump Power", Range = {50, 500}, Increment = 10, CurrentValue = 50, Callback = function(v) jumpPowerValue = v end })
MoveTab:CreateToggle({ Name = "Infinite Jump", Callback = function(state) infJumpEnabled = state end })

MoveTab:CreateSection("Fly (Titan Support)")
MoveTab:CreateSlider({ Name = "Fly Speed", Range = {16, 400}, Increment = 1, CurrentValue = 50, Callback = function(v) flySpeed = v end })
MoveTab:CreateToggle({ Name = "Enable Fly", Callback = function(state) flyEnabled = state; if not state then cleanFlyMovers() end end })

local CombatTab = Window:CreateTab("Combat")
CombatTab:CreateSection("God Mode (Auto Reset)")
CombatTab:CreateToggle({ Name = "Enable God Mode", CurrentValue = false, Callback = function(state) autoResetEnabled = state end })
CombatTab:CreateSlider({ Name = "Reset at HP (%)", Range = {1, 100}, Increment = 1, CurrentValue = 80, Callback = function(v) resetPercent = v end })

CombatTab:CreateSection("Auto Skills")
local autoSkillEnabled = false
local activeKeys = {}
local KeyList = {"Q", "E", "R", "T", "Y", "F", "G", "H", "J", "Z", "X", "C", "V", "B", "Space"}
for _, k in ipairs(KeyList) do CombatTab:CreateToggle({ Name = k, Callback = function(s) activeKeys[k] = s end }) end
local skillDelay = 1
CombatTab:CreateSlider({ Name = "Skill Delay", Range = {0.1, 5}, Increment = 0.1, CurrentValue = 1, Callback = function(v) skillDelay = v end })
CombatTab:CreateToggle({ Name = "Enable Auto Skills", Callback = function(state)
    autoSkillEnabled = state
    if state then
        task.spawn(function()
            while autoSkillEnabled do
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if char and hum and hum.Health > 0 then
                    for _, k in ipairs(KeyList) do
                        if activeKeys[k] then
                            pcall(function() VirtualInputManager:SendKeyEvent(true, Enum.KeyCode[k], false, game) end)
                            task.wait(0.05)
                            pcall(function() VirtualInputManager:SendKeyEvent(false, Enum.KeyCode[k], false, game) end)
                            task.wait(0.05)
                        end
                    end
                end
                task.wait(skillDelay)
            end
        end)
    end
end })

CombatTab:CreateSection("Auto Tap (Poly Hub)")
CombatTab:CreateSlider({ Name = "Tap Delay", Range = {0.05, 1}, Increment = 0.05, CurrentValue = 0.1, Callback = function(v) clickDelay = v end })
CombatTab:CreateToggle({
    Name = "Enable Auto Tap",
    CurrentValue = false,
    Callback = function(state)
        autoClickEnabled = state
    end
})

-- ===== НОВАЯ СЕКЦИЯ: R SPAM MACRO =====
CombatTab:CreateSection("R Spam Macro")
CombatTab:CreateSlider({
    Name = "R Spam Delay (s)",
    Range = {0.001, 0.1},
    Increment = 0.001,
    CurrentValue = 0.001,
    Callback = function(v) rSpamDelay = v end
})
rSpamToggle = CombatTab:CreateToggle({
    Name = "Enable R Spam (Z)",
    CurrentValue = false,
    Callback = function(state)
        rSpamEnabled = state
    end
})

local VisualsTab = Window:CreateTab("Visuals")
VisualsTab:CreateSection("ESP")
VisualsTab:CreateToggle({ Name = "Enable Enemy ESP", Callback = function(state) espEnabled = state end })
VisualsTab:CreateToggle({ Name = "Enable Player ESP", Callback = function(state) playerEspEnabled = state end })
VisualsTab:CreateToggle({ Name = "Enable Item ESP", Callback = function(state) itemEspEnabled = state end })

local AutoPlayTab = Window:CreateTab("Auto Play")
AutoPlayTab:CreateSection("Auto Ready (Zone)")
AutoPlayTab:CreateToggle({ Name = "Enable Auto Ready", Callback = function(state) autoReadyEnabled = state end })

AutoPlayTab:CreateSection("Auto Vote")
AutoPlayTab:CreateDropdown({
    Name = "Select Vote Mode",
    Options = {
        "Normal", "Hard", "Extreme", "Insane", "Nightmare",
        "BossRush", "ThunderStorm", "Zombie", "ZombieV2", "Christmas",
        "Hell", "DarkDimension", "Astro", "AstroV2", "BattleArmorAct1",
        "Soundwave", "Halloween"
    },
    CurrentOption = {"Normal"},
    MultipleOptions = false,
    Callback = function(option) selectedVoteMode = option[1] end,
})
AutoPlayTab:CreateToggle({ Name = "Enable Auto Vote", Callback = function(state) autoVoteEnabled = state end })

-- ===== ВКЛАДКА MISC =====
local MiscTab = Window:CreateTab("Misc")

MiscTab:CreateSection("VaisHub Auto Collect Items")
MiscTab:CreateToggle({
    Name = "Enable Auto Collect Items (Master)",
    CurrentValue = false,
    Callback = function(state)
        autoCollectItemsTurn = state
        if not state then
            isCollectingItemsBusy = false
            pcall(function()
                local cam = workspace.CurrentCamera
                if cam then cam.CameraType = Enum.CameraType.Custom end
            end)
        end
    end
})

for _, entry in ipairs(collectableItemsList) do
    MiscTab:CreateToggle({
        Name = entry.name,
        CurrentValue = false,
        Callback = function(state)
            entry.enabled = state
        end
    })
end

LocalPlayer.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

Rayfield:Notify({ Title = "Gman Hub", Content = "ESP Fix, J Key, VaisHub Auto Collect Items, Player/Item ESP, Fixed Auto Vote & R Spam (Z) Loaded.", Duration = 5 })
