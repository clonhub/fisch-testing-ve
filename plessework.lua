local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Rayfield:CreateWindow({
    Name = "Sasware | Fisch | v1.3beta",
    LoadingTitle = "Sasware Interface",
    LoadingSubtitle = "by AI Assistant",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "Sasware_Fisch",
        FileName = "Config"
    },
    KeySystem = false
})

-- Services and utilities from the original script
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local VirtualInputManager = Instance.new("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local VeryImportantPart = Instance.new("Part")
VeryImportantPart.Name = "SpawnBox"
local prio = Instance.new("IntValue", VeryImportantPart)
prio.Name = "priority"
prio.Value = 10
local name = Instance.new("StringValue", VeryImportantPart)
name.Name = "zonename"
name.Value = "???"

local Toasts = loadstring(game:HttpGet("https://raw.githubusercontent.com/centerepic/sasware-fisch/refs/heads/main/toasts.lua"))()
local VelocityFly = loadstring(game:HttpGet("https://raw.githubusercontent.com/centerepic/VelocityFly/main/VelocityFly.lua"))()

-- State and configuration from the original script
local State = {
    GettingMeteor = false,
    OwnedBoats = {},
    LastToolReset = os.clock(),
    ToolResetCooldown = 5,
}
local Configuration = {
    CheckSafeRange = 50,
}
local Unloaded = false
local CurrentTool = nil
local ZoneFishOrigin = nil

-- Interface paths from the original script
local Interface = {
    FishRadar = ReplicatedStorage.resources.items.items["Fish Radar"]["Fish Radar"],
    TeleportSpots = workspace:WaitForChild("world"):WaitForChild("spawns"):WaitForChild("TpSpots"),
    Inventory = LocalPlayer.PlayerGui:WaitForChild("hud"):WaitForChild("safezone"):WaitForChild("backpack"),
    MeteorItems = workspace:WaitForChild("active"):WaitForChild("meteorItems"),
    PlayerData = workspace:WaitForChild("PlayerStats"):WaitForChild(LocalPlayer.Name):WaitForChild("T"):GetChildren()[1],
    NPCs = workspace:WaitForChild("world"):WaitForChild("npcs"),
    BoatModels = ReplicatedStorage:WaitForChild("resources"):WaitForChild("replicated"):WaitForChild("instances"):WaitForChild("vessels"),
    Active = workspace:WaitForChild("active"),
    ActiveBoats = workspace:WaitForChild("active"):WaitForChild("boats"),
}

-- Remotes from the original script
local Remotes = {
    ReelFinished = ReplicatedStorage.events:WaitForChild("reelfinished "),
    SellAll = ReplicatedStorage.events:WaitForChild("SellAll"),
    Power = workspace:WaitForChild("world"):WaitForChild("npcs"):WaitForChild("Merlin"):WaitForChild("Merlin"):WaitForChild("power"),
    Luck = workspace:WaitForChild("world"):WaitForChild("npcs"):WaitForChild("Merlin"):WaitForChild("Merlin"):WaitForChild("luck"),
}

-- Utility functions from the original script
local Utils = {}
function Utils.CountInstances(Parent, Name)
    local Count = 0
    for _, Instance in next, Parent:GetChildren() do
        if Instance.Name == Name then
            Count += 1
        end
    end
    return Count
end

function Utils:BreakVelocity()
    if LocalPlayer.Character then
        task.spawn(function()
            for i = 20, 1, -1 do
                RunService.Heartbeat:Wait()
                for _, Part in next, LocalPlayer.Character:GetDescendants() do
                    if Part:IsA("BasePart") then
                        Part.Velocity = Vector3.new(0, 0, 0)
                        Part.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                    end
                end
            end
        end)
    end
end

function Utils.ToggleLocationCC(Value)
    local LocationCC = Lighting:FindFirstChild("location")
    if LocationCC then
        LocationCC.Enabled = Value
    end
end

function Utils.GameNotify(Message)
    ReplicatedStorage.events.anno_localthoughtbig:Fire(Message, nil, nil, nil, "Exotic")
end

function Utils.GetCharacters()
    local Characters = {}
    for _, Player in next, Players:GetPlayers() do
        if Player.Character then
            table.insert(Characters, Player.Character)
        end
    end
    return Characters
end

function Utils.Net(Type, Index)
    return ReplicatedStorage.packages.Net:FindFirstChild(Type .. "/" .. Index)
end

function Utils.Character()
    return LocalPlayer.Character
end

function Utils.Humanoid()
    local Character = Utils.Character()
    if Character then
        return Character:FindFirstChildOfClass("Humanoid")
    end
    return nil
end

function Utils.CastTo(A, B, Params)
    local Direction = (B - A)
    return workspace:Raycast(A, Direction, Params)
end

function Utils.SafePosition(Position, Range)
    local Characters = Utils.GetCharacters()
    local RayParams = RaycastParams.new()
    RayParams.FilterType = Enum.RaycastFilterType.Exclude
    RayParams.RespectCanCollide = true
    RayParams.FilterDescendantsInstances = Characters

    for _, Character in next, Characters do
        local Head = Character:FindFirstChild("Head")
        local Pivot = Character:GetPivot()
        if Head then
            local Raycast = Utils.CastTo(Position, Head.Position, RayParams)
            if Raycast then
                return false
            end
        end
        if Pivot then
            local Distance = (Position - Pivot.Position).Magnitude * 0.5
            if Distance <= Range then
                return false
            end
        end
    end
    return true
end

function Utils.TP(Target, CheckSafe)
    local Pivot
    if typeof(Target) == "CFrame" then
        Pivot = Target
    elseif typeof(Target) == "Vector3" then
        Pivot = CFrame.new(Target)
    elseif typeof(Target) == "PVInstance" then
        Pivot = Target:GetPivot()
    elseif typeof(Target) == "BasePart" then
        Pivot = Target:GetPivot()
    elseif typeof(Target) == "Model" then
        Pivot = Target:GetPivot()
    end
    if CheckSafe then
        if not Utils.SafePosition(Pivot.Position, Configuration.CheckSafeRange) then
            return false
        end
    end
    local Character = Utils.Character()
    if Character then
        Character:PivotTo(Pivot)
        return true
    end
    return false
end

function Utils.EliminateVelocity(Model)
    for _, Part in next, Model:GetDescendants() do
        if Part:IsA("BasePart") then
            Part.Velocity = Vector3.new(0, 0, 0)
            Part.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
        end
    end
    return nil
end

function Utils.GenericToast(Duration, Message, CustomTitle)
    local MessageTitle = CustomTitle or "Sasware"
    Toasts.CreateToast(HttpService:GenerateGUID(false), MessageTitle, Message, "rbxassetid://18259985431", Duration)
end

function Utils.GetUsernameMatch(PartialName)
    local BestMatch = nil
    local BestMatchLength = 0
    for _, Player in next, Players:GetPlayers() do
        if string.find(Player.Name:lower(), PartialName:lower()) then
            if #Player.Name > BestMatchLength then
                BestMatch = Player
                BestMatchLength = #Player.Name
            end
        end
    end
    return BestMatch
end

function Utils.CharacterChildAdded(Child)
    if Child:IsA("Tool") then
        CurrentTool = Child
        if Toggles.ServerStresser.Value then
            local FishModel = Child:WaitForChild("Fish", 1)
            if FishModel then
                FishModel:Destroy()
            end
            task.delay(0.5, function()
                for i, v in next, Child:GetDescendants() do
                    if v:IsA("BasePart") then
                        v.Anchored = true
                    end
                end
            end)
        end
    elseif Child:IsA("Humanoid") then
        local connection1 = Child.StateChanged:Connect(function()
            if Toggles.ZoneFish.Value then
                for _, State in next, Enum.HumanoidStateType:GetEnumItems() do
                    if State ~= Enum.HumanoidStateType.Running then
                        Child:SetStateEnabled(State, false)
                    end
                end
                Child:ChangeState(Enum.HumanoidStateType.Running)
            end
        end)
        local connection2 = Child.Died:Once(function()
            Toggles.ZoneFish:SetValue(false)
        end)
        table.insert(Collection, connection1)
        table.insert(Collection, connection2)
    end
end

function Utils.CharacterChildRemoved(Child)
    if Child:IsA("Tool") then
        CurrentTool = nil
    end
end

function Utils.CharacterAdded(Character)
    for _, Child in next, Character:GetChildren() do
        Utils.CharacterChildAdded(Child)
    end
    local connection1 = Character.ChildAdded:Connect(Utils.CharacterChildAdded)
    local connection2 = Character.ChildRemoved:Connect(Utils.CharacterChildRemoved)
    table.insert(Collection, connection1)
    table.insert(Collection, connection2)
    local Zone = Character:WaitForChild("zone", 1)
    if Zone then
        local connection = RunService.RenderStepped:Connect(function()
            if Toggles.DisablePeakEffects.Value then
                Zone.Value = VeryImportantPart
            end
        end)
        table.insert(Collection, connection)
    end
end

function Utils.Capitalize(String)
    return string.upper(string.sub(String, 1, 1)) .. string.sub(String, 2)
end

function Utils.GetNPC(Type, Single)
    local function GetNPCType(NPC)
        local NPCType = "Unknown"
        if NPC:FindFirstChild("shipwright") then
            NPCType = "Shipwright"
        elseif NPC:FindFirstChild("merchant") then
            NPCType = "Merchant"
        elseif NPC:FindFirstChild("angler") then
            NPCType = "Angler"
        end
        return NPCType
    end
    local NPCs = Interface.NPCs:GetChildren()
    local Results = {}
    for _, Character in next, NPCs do
        local NPCType = GetNPCType(Character)
        if NPCType == Type then
            if Single then
                return Character
            else
                table.insert(Results, Character)
            end
        end
    end
    return nil
end

function Utils.BoatsChanged()
    local Boats = Interface.PlayerData.Boats:GetChildren()
    State.OwnedBoats = {}
    for _, Boat in next, Boats do
        table.insert(State.OwnedBoats, Boat.Name)
    end
    Options.BoatSpawnDropdown:Set(State.OwnedBoats)
end

function Utils.UpdateShopDropdown()
    local Items = workspace:WaitForChild("world"):WaitForChild("interactables"):GetChildren()
    local Values = {}
    for _, Item in next, Items do
        table.insert(Values, Item.Name)
    end
    Options.RemoteShopDropdown:Set(Values)
end

function Utils.MountShakeUI(ShakeUI)
    local SafeZone = ShakeUI:WaitForChild("safezone", 5)
    local function HandleButton(Button)
        Button.Selectable = true
        if Button:IsDescendantOf(game) then
            GuiService.SelectedObject = Button
        end
    end
    if not SafeZone then
        warn("Unable to mount shake UI.")
        return
    end
    if Toggles.CenterShake.Value then
        local Connect = SafeZone:WaitForChild("connect", 1)
        if Connect then
            Connect.Enabled = false
        end
        SafeZone.Size = UDim2.fromOffset(0, 0)
        SafeZone.Position = UDim2.fromScale(0.5, 0.5)
        SafeZone.AnchorPoint = Vector2.new(0.5, 0.5)
    end
    if Toggles.AutoShake.Value then
        local Connection = SafeZone.ChildAdded:Connect(function(Child)
            if not Child:IsA("ImageButton") then return end
            if replicatesignal then
                replicatesignal(Child.MouseButton1Click)
                task.delay(0.05, function() Child:Destroy() end)
                return
            end
            local Done = false
            task.spawn(function()
                repeat
                    RunService.Heartbeat:Wait()
                    HandleButton(Child)
                until Done
            end)
            task.spawn(function()
                repeat
                    RunService.Heartbeat:Wait()
                until not Child or not Child:IsDescendantOf(SafeZone)
                Done = true
            end)
        end)
        if not replicatesignal then
            repeat
                RunService.Heartbeat:Wait()
                if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(SafeZone) then
                    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
                    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
                end
                RunService.Heartbeat:Wait()
            until not SafeZone:IsDescendantOf(LocalPlayer.PlayerGui)
            Connection:Disconnect()
            GuiService.SelectedObject = nil
        end
    end
end

-- Collection for cleanup
local Collection = {}
local OnUnload = Instance.new("BindableEvent")

local function Collect(Item)
    table.insert(Collection, Item)
end

-- Teleport and Fishing Zones from the original script
local TeleportLocations = {}
local TeleportLocations_DropDownValues = {}
for _, Location in next, Interface.TeleportSpots:GetChildren() do
    TeleportLocations[Utils.Capitalize(Location.Name)] = Location.Position + Vector3.new(0, 6, 0)
end
for Name, Position in next, TeleportLocations do
    table.insert(TeleportLocations_DropDownValues, Name)
end
table.sort(TeleportLocations_DropDownValues)

local FishingZones = {}
for _, Zone in next, workspace:WaitForChild("zones"):WaitForChild("fishing"):GetChildren() do
    if not FishingZones[Zone.Name] then
        FishingZones[Zone.Name] = Zone
    end
end
local FishingZones_DropDownValues = {}
for Name, Zone in next, FishingZones do
    table.insert(FishingZones_DropDownValues, Name)
end

-- Rayfield UI Tabs
local MainTab = Window:CreateTab("Main", "fish")
local AutomationTab = Window:CreateTab("Automation", "robot")
local VisualsTab = Window:CreateTab("Visuals", "eye")
local VulnerabilitiesTab = Window:CreateTab("Vulnerabilities", "alert-triangle")
local SettingsTab = Window:CreateTab("Settings", "settings")

-- Fishing Section
local FishingSection = MainTab:CreateSection("Fishing")
local CastingSection = MainTab:CreateSection("Casting")
local ReelingSection = MainTab:CreateSection("Reeling")
local OtherSection = MainTab:CreateSection("Other")

-- Casting Toggles
local AutoCast = CastingSection:CreateToggle({
    Name = "Auto-cast",
    CurrentValue = false,
    Flag = "AutoCast",
    Callback = function(Value)
        if Value then
            coroutine.resume(AutoCastCoroutine)
        end
    end
})

local PerfectCast = CastingSection:CreateToggle({
    Name = "Always perfect [Server]",
    CurrentValue = false,
    Flag = "PerfectCast",
    Callback = function(Value)
        -- Hook logic is handled in RenderStepped
    end
})

local InstantBob = CastingSection:CreateToggle({
    Name = "Instant bob [Blatant]",
    CurrentValue = false,
    Flag = "InstantBob",
    Callback = function(Value)
        -- Handled in RenderStepped
    end
})

-- Reeling Toggles
local AutoReel = ReelingSection:CreateToggle({
    Name = "Auto-reel [Legit]",
    CurrentValue = false,
    Flag = "AutoReel",
    Callback = function(Value)
        if Value then
            InstantReel:SetValue(false)
            coroutine.resume(AutoReelCoroutine)
        end
    end
})

local InstantReel = ReelingSection:CreateToggle({
    Name = "Insta-reel [Blatant]",
    CurrentValue = false,
    Flag = "InstantReel",
    Callback = function(Value)
        if Value then
            AutoReel:SetValue(false)
            coroutine.resume(AutoReelCoroutine)
        end
    end
})

local PerfectReel = ReelingSection:CreateToggle({
    Name = "Always perfect",
    CurrentValue = false,
    Flag = "PerfectReel",
    Callback = function(Value)
        -- Hook logic is handled in RenderStepped
    end
})

-- Other Toggles
local AutoShake = OtherSection:CreateToggle({
    Name = "Auto shake",
    CurrentValue = false,
    Flag = "AutoShake",
    Callback = function(Value)
        if Value then
            coroutine.resume(AutoClickCoroutine)
        end
    end
})

local CenterShake = OtherSection:CreateToggle({
    Name = "Center-shake [Improves AutoShake]",
    CurrentValue = false,
    Flag = "CenterShake",
    Callback = function(Value)
        -- Handled in MountShakeUI
    end
})

-- Teleports Section
local TeleportsSection = MainTab:CreateSection("Teleports")
local TeleportsDropdown = TeleportsSection:CreateDropdown({
    Name = "Select location",
    Options = TeleportLocations_DropDownValues,
    CurrentOption = {TeleportLocations_DropDownValues[1]},
    MultipleOptions = false,
    Flag = "TeleportsDropdown",
    Callback = function(Option)
        -- No immediate action; used in Teleport button
    end
})

TeleportsSection:CreateButton({
    Name = "Teleport",
    Callback = function()
        local Selected = TeleportsDropdown.CurrentOption[1]
        local Position = TeleportLocations[Selected]
        if Position then
            Utils.TP(Position)
        end
    end
})

-- Utilities Section
local UtilitiesSection = MainTab:CreateSection("Utilities")
local FakeFishRadar = UtilitiesSection:CreateToggle({
    Name = "Fish radar",
    CurrentValue = false,
    Flag = "FakeFishRadar",
    Callback = function(Value)
        local FishRadarTool = Instance.new("Tool")
        local FakeFishRadar = Interface.FishRadar:Clone()
        for _, Child in next, FakeFishRadar:GetChildren() do
            Child.Parent = FishRadarTool
        end
        FakeFishRadar:Destroy()
        FishRadarTool.radar.Enabled = false
        FishRadarTool.radar.ui.UIStroke.Color = Color3.fromRGB(204, 128, 255)
        FishRadarTool.Parent = LocalPlayer.PlayerScripts
        if Value then
            for _, Connection in next, getconnections(FishRadarTool.Activated) do
                local cf = Connection.Function
                debug.setupvalue(cf, 1, false)
                setthreadidentity(2)
                task.spawn(Connection.Function)
                setthreadidentity(7)
            end
            FishRadarTool.radar.Enabled = true
        else
            FishRadarTool:Destroy()
        end
})

local FakeFishRadarKeybind = UtilitiesSection:CreateKeybind({
    Name = "Fish radar keybind",
    CurrentKeybind = "Insert",
    Flag = "FakeFishRadarKeybind",
    Callback = function(Keybind)
        FakeFishRadar:SetValue(not FakeFishRadar.CurrentValue)
    end
})

local DisablePeakEffects = UtilitiesSection:CreateToggle({
    Name = "Disable oxygen/temperature",
    CurrentValue = false,
    Flag = "DisablePeakEffects",
    Callback = function(Value)
        -- Handled in CharacterAdded
    end
})

local InfiniteOxygen = UtilitiesSection:CreateToggle({
    Name = "Infinite oxygen [Water]",
    CurrentValue = false,
    Flag = "InfiniteOxygen",
    Callback = function(Value)
        local FakeTank = Instance.new("Glue")
        FakeTank.Name = "DivingTank"
        FakeTank:SetAttribute("Tier", 9e9)
        if Value then
            FakeTank.Parent = LocalPlayer.Character
        else
            FakeTank.Parent = nil
        end
        OnUnload.Event:Once(function()
            FakeTank:Destroy()
        end)
    end
})

local AntiAFK = UtilitiesSection:CreateToggle({
    Name = "Anti-AFK",
    CurrentValue = false,
    Flag = "AntiAFK",
    Callback = function(Value)
        if Value then
            local connection = LocalPlayer.Idled:Connect(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
            Collect(connection)
        end
    end
})

UtilitiesSection:CreateLabel("Performance")

local DestroyFish = UtilitiesSection:CreateToggle({
    Name = "No fish models",
    CurrentValue = false,
    Flag = "DestroyFish",
    Callback = function(Value)
        -- Handled in ChildAdded for active workspace
    end
})

local DisableRendering = UtilitiesSection:CreateToggle({
    Name = "Disable rendering [+FPS]",
    CurrentValue = false,
    Flag = "DisableRendering",
    Callback = function(Value)
        RunService:Set3dRenderingEnabled(not Value)
    end
})

local DisableInventory = UtilitiesSection:CreateToggle({
    Name = "Disable custom inventory [+FPS]",
    CurrentValue = false,
    Flag = "DisableInventory",
    Callback = function(Value)
        local Inventory = Interface.Inventory
        if Inventory then
            Inventory.Visible = not Value
            StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, Value)
        end
    end
})

UtilitiesSection:CreateLabel("Tools")

local SpamTool = UtilitiesSection:CreateToggle({
    Name = "Spam equipped tool",
    CurrentValue = false,
    Flag = "SpamTool",
    Callback = function(Value)
        -- Handled in RenderStepped
    end
})

-- Remote Shop Section
local ShopSection = MainTab:CreateSection("Remote Shop")
local RemoteShopDropdown = ShopSection:CreateDropdown({
    Name = "Target item",
    Options = {},
    CurrentOption = {""},
    MultipleOptions = false,
    Flag = "RemoteShopDropdown",
    Callback = function(Option)
        -- No immediate action; used in Buy Item button
    end
})

ShopSection:CreateButton({
    Name = "Buy Item",
    Callback = function()
        local Selected = RemoteShopDropdown.CurrentOption[1]
        local Item = workspace:WaitForChild("world"):WaitForChild("interactables"):FindFirstChild(Selected)
        if Item then
            local Origin = LocalPlayer.Character:GetPivot()
            local LockPositionConnection = RunService.Heartbeat:Connect(function()
                Utils.TP(Item:GetPivot())
            end)
            task.wait(0.3)
            for _, Descendant in next, Item:GetDescendants() do
                if Descendant:IsA("ProximityPrompt") then
                    fireproximityprompt(Descendant)
                    break
                end
            end
            task.wait(0.3)
            LockPositionConnection:Disconnect()
            Utils.TP(Origin.Position)
            Utils:BreakVelocity()
        end
    end
})

ShopSection:CreateLabel("Merlin")

local MerlinAmount = ShopSection:CreateSlider({
    Name = "Item amount",
    Range = {1, 1000},
    Increment = 1,
    CurrentValue = 1,
    Flag = "MerlinAmount",
    Callback = function(Value)
        -- No immediate action; used in Buy Power/Luck buttons
    end
})

ShopSection:CreateButton({
    Name = "Buy Power",
    Callback = function()
        local Amount = MerlinAmount.CurrentValue
        for i = 1, Amount do
            task.spawn(function()
                Remotes.Power:InvokeServer()
            end)
        end
    end
})

ShopSection:CreateButton({
    Name = "Buy Luck",
    Callback = function()
        local Amount = MerlinAmount.CurrentValue
        for i = 1, Amount do
            task.spawn(function()
                Remotes.Luck:InvokeServer()
            end)
        end
    end
})

-- Boat Section
local BoatSection = MainTab:CreateSection("Boat")
local BoatSpawnDropdown = BoatSection:CreateDropdown({
    Name = "Select boat",
    Options = State.OwnedBoats,
    CurrentOption = {State.OwnedBoats[1] or ""},
    MultipleOptions = false,
    Flag = "BoatSpawnDropdown",
    Callback = function(Option)
        -- No immediate action; used in Remote-Spawn Boat button
    end
})

BoatSection:CreateButton({
    Name = "Remote-Spawn Boat",
    Callback = function()
        Window:Toggle()
        local BoatSpawnLocation = LocalPlayer.Character:GetPivot().Position
        local BoatPreview = nil
        local BoatName = BoatSpawnDropdown.CurrentOption[1]
        local ShipwrightNPC = Utils.GetNPC("Shipwright", true)
        if not ShipwrightNPC then
            Utils.GenericToast(3, "Shipwright not found.")
            Window:Toggle()
            return
        end
        if not BoatName then
            Utils.GenericToast(3, "Please select a boat.")
            Window:Toggle()
            return
        end
        if Interface.BoatModels:FindFirstChild(BoatName) then
            BoatPreview = Interface.BoatModels:FindFirstChild(BoatName):Clone()
            BoatPreview.Parent = Camera
        else
            BoatPreview = Instance.new("Model")
        end
        for _, Part in next, BoatPreview:GetDescendants() do
            if Part:IsA("BasePart") then
                Part.Anchored = true
                Part.CanCollide = false
                Part.CanTouch = false
            end
        end
        local Origin = LocalPlayer.Character:GetPivot()
        Camera.CameraType = Enum.CameraType.Scriptable
        TweenService:Create(Camera, TweenInfo.new(0.5), {
            CFrame = CFrame.new(Origin.Position + Vector3.new(0, 80, 0), Origin.Position),
        }):Play()
        task.wait(0.5)
        UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
        local CameraMotionConnection
        CameraMotionConnection = RunService.RenderStepped:Connect(function()
            local Delta = UserInputService:GetMouseDelta()
            local X, Y = Delta.X, Delta.Y
            Camera.CFrame = Camera.CFrame * CFrame.Angles(0, math.rad(-X * 0.5), 0) * CFrame.Angles(math.rad(-Y * 0.5), 0, 0)
            local Params = RaycastParams.new()
            Params.FilterType = Enum.RaycastFilterType.Exclude
            Params.FilterDescendantsInstances = { LocalPlayer.Character, BoatPreview }
            local CameraHit = workspace:Raycast(Camera.CFrame.Position, Camera.CFrame.LookVector * 500, Params)
            if CameraHit then
                BoatSpawnLocation = CameraHit.Position + Vector3.new(0, 10, 0)
                BoatPreview:PivotTo(CFrame.new(BoatSpawnLocation))
            end
        end)
        local InputConnection
        InputConnection = UserInputService.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                InputConnection:Disconnect()
                CameraMotionConnection:Disconnect()
                Camera.CameraType = Enum.CameraType.Custom
                UserInputService.MouseBehavior = Enum.MouseBehavior.Default
                LocalPlayer.Character:PivotTo(ShipwrightNPC:GetPivot())
                task.wait(0.3)
                fireproximityprompt(ShipwrightNPC.dialogprompt)
                local Result = ShipwrightNPC.shipwright.giveUI:InvokeServer()
                BoatPreview:Destroy()
                if Result then
                    Utils.Net("RF", "Boats/Spawn"):InvokeServer(BoatName)
                    Utils.Net("RE", "Boats/Close"):FireServer()
                    LocalPlayer.PlayerGui.hud.safezone.shipwright.Visible = false
                    repeat
                        task.wait(0.5)
                    until Interface.ActiveBoats:FindFirstChild(LocalPlayer.Name)
                    local Ship = Interface.ActiveBoats:FindFirstChild(LocalPlayer.Name):FindFirstChildOfClass("Model")
                    local Seat = Ship:FindFirstChildOfClass("VehicleSeat")
                    local SitPrompt = Seat:WaitForChild("sitprompt")
                    task.wait(0.5)
                    fireproximityprompt(SitPrompt)
                    task.wait(0.5)
                    for i = 1, 60 do
                        task.wait()
                        Ship:PivotTo(CFrame.new(BoatSpawnLocation))
                    end
                    Ship.PlanePart.Rotation = Vector3.new(0, 0, 0)
                    local WaterRayParams = RaycastParams.new()
                    WaterRayParams.FilterType = Enum.RaycastFilterType.Include
                    WaterRayParams.FilterDescendantsInstances = { workspace.Terrain }
                    WaterRayParams.IgnoreWater = false
                    local WaterHeight = workspace:Raycast(Ship.PlanePart.Position + Vector3.new(0, 100, 0), Vector3.new(0, -255, 0))
                    if WaterHeight then
                        Ship.PlanePart.Position = Ship.PlanePart.Position * Vector3.new(1, 0, 1) + Vector3.new(0, 127, 0)
                    end
                end
                Window:Toggle()
            end
        end)
    end
})

-- Automation Section
local AutomationMiscSection = AutomationTab:CreateSection("Environmental")
local AutoMeteor = AutomationMiscSection:CreateToggle({
    Name = "Auto-Meteor",
    CurrentValue = false,
    Flag = "AutoMeteor",
    Callback = function(Value)
        if Value then
            local connection = Interface.MeteorItems.ChildAdded:Connect(function(Item)
                if AutoMeteor.CurrentValue then
                    State.GettingMeteor = true
                    local Origin = LocalPlayer.Character:GetPivot()
                    local Prompt = Item:WaitForChild("Center"):WaitForChild("prompt", 5)
                    local Center = Prompt.Parent
                    local TPConnection = RunService.PostSimulation:Connect(function()
                        Utils.TP(Center:GetPivot() - (Vector3.yAxis * 5))
                    end)
                    task.delay(2, function()
                        fireproximityprompt(Prompt)
                    end)
                    task.delay(4, function()
                        TPConnection:Disconnect()
                        Utils.TP(Origin)
                        State.GettingMeteor = false
                    end)
                end
            end)
            Collect(connection)
        end
    end
})

local AutomationFishingSection = AutomationTab:CreateSection("Fishing")
local ZoneFish = AutomationFishingSection:CreateToggle({
    Name = "Zone-fish",
    CurrentValue = false,
    Flag = "ZoneFish",
    Callback = function(Value)
        if Value then
            InfiniteOxygen:SetValue(true)
            ZoneFishOrigin = LocalPlayer.Character:GetPivot()
        else
            for _, State in next, Enum.HumanoidStateType:GetEnumItems() do
                LocalPlayer.Character.Humanoid:SetStateEnabled(State, true)
            end
            if ZoneFishOrigin then
                LocalPlayer.Character.Humanoid:UnequipTools()
                for _ = 1, 10 do
                    task.wait()
                    Utils.TP(ZoneFishOrigin.Position)
                end
                ZoneFishOrigin = nil
            end
        end
    end
})

local ZoneFishDropdown = AutomationFishingSection:CreateDropdown({
    Name = "Select zone",
    Options = FishingZones_DropDownValues,
    CurrentOption = {FishingZones_DropDownValues[1]},
    MultipleOptions = false,
    Flag = "ZoneFishDropdown",
    Callback = function(Option)
        -- No immediate action; used in ZoneFish logic
    end
})

local AutomationEconomySection = AutomationTab:CreateSection("Economy")
local AutoSell = AutomationEconomySection:CreateToggle({
    Name = "Auto-sell",
    CurrentValue = false,
    Flag = "AutoSell",
    Callback = function(Value)
        if Value then
            coroutine.resume(ShopUpdateCoroutine)
        end
    end
})

-- Visuals Section
local GameVisualsSection = VisualsTab:CreateSection("In-game")
local NoLocationCC = GameVisualsSection:CreateToggle({
    Name = "No ambient",
    CurrentValue = false,
    Flag = "NoLocationCC",
    Callback = function(Value)
        Utils.ToggleLocationCC(not Value)
    end
})

-- Vulnerabilities Section
local GameplayDisruptionSection = VulnerabilitiesTab:CreateSection("Gameplay Disruption")
local ServerStresser = GameplayDisruptionSection:CreateToggle({
    Name = "Lag/Crash server",
    CurrentValue = false,
    Flag = "ServerStresser",
    Callback = function(Value)
        if not Value then
            game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
        else
            Utils.TP(LocalPlayer.Character:GetPivot().Position + Vector3.new(0, 9e9, 0))
            coroutine.resume(ServerStressCoroutine)
        end
    end
})

GameplayDisruptionSection:CreateLabel("The server lagger is irreversible and you will be forced to rejoin if you want to disable it.")

local VulnSection = VulnerabilitiesTab:CreateSection("Vulnerabilities")
VulnSection:CreateLabel("dupe coming 2025")

-- Settings Section
local MenuSection = SettingsTab:CreateSection("Menu")
MenuSection:CreateButton({
    Name = "Unload",
    Callback = function()
        Toasts.CancelAllToasts()
        RunService:Set3dRenderingEnabled(true)
        VelocityFly:Toggle(false)
        for _, Item in ipairs(Collection) do
            if typeof(Item) == "RBXScriptConnection" then
                Item:Disconnect()
            end
            if type(Item) == "thread" then
                coroutine.close(Item)
            end
        end
        local Inventory = Interface.Inventory
        if Inventory then
            Inventory.Visible = true
            StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
        end
        Utils.ToggleLocationCC(true)
        if ZoneFish.CurrentValue then
            task.defer(function()
                LocalPlayer.Character.Humanoid:UnequipTools()
                for _ = 1, 10 do
                    task.wait()
                    Utils.TP(ZoneFishOrigin.Position)
                end
                ZoneFishOrigin = nil
            end)
        end
        OnUnload:Fire()
        Toasts = nil
        VelocityFly = nil
        getgenv().sasware_fisch_unload = nil
        Utils.GenericToast(3, "Unloaded successfully!")
        Unloaded = true
        Rayfield:Destroy()
    end
})

local MenuKeybind = MenuSection:CreateKeybind({
    Name = "Menu keybind",
    CurrentKeybind = "RightControl",
    Flag = "MenuKeybind",
    Callback = function(Keybind)
        Window:Toggle()
    end
})

local Rainbow = MenuSection:CreateToggle({
    Name = "Rainbow UI",
    CurrentValue = false,
    Flag = "Rainbow",
    Callback = function(Value)
        -- Handled in RenderStepped
    end
})

-- Coroutines from the original script
local ServerStressCoroutine = coroutine.create(function()
    local Backpack = LocalPlayer.Backpack
    local function IsFish(Tool)
        return Tool:FindFirstChild("fishscript") or (Tool:GetAttribute("IsFish") == true)
    end
    while task.wait(5) do
        if not ServerStresser.CurrentValue then
            continue
        end
        for i, Tool in next, Backpack:GetChildren() do
            task.spawn(function()
                if IsFish(Tool) then
                    Tool:SetAttribute("IsFish", true)
                    local FishModel = Tool:FindFirstChild("Fish")
                    if FishModel then
                        FishModel:Destroy()
                    end
                    Tool.Parent = LocalPlayer.Character
                end
            end)
        end
        LocalPlayer.Character.Humanoid:UnequipTools()
    end
end)

local AutoClickCoroutine = coroutine.create(function()
    Collect(LocalPlayer.PlayerGui.ChildAdded:Connect(function(Child)
        if Child.Name == "shakeui" and Child:IsA("ScreenGui") then
            Utils.MountShakeUI(Child)
        end
    end))
end)

local AutoReelCoroutine = coroutine.create(function()
    while true do
        RunService.RenderStepped:Wait()
        local ReelUI = LocalPlayer.PlayerGui:FindFirstChild("reel")
        if not ReelUI then
            continue
        end
        if InstantReel.CurrentValue then
            local Bar = ReelUI:FindFirstChild("bar")
            if Bar then
                local ReelScript = Bar:FindFirstChild("reel")
                if ReelScript and ReelScript.Enabled == true then
                    Remotes.ReelFinished:FireServer(100, PerfectReel.CurrentValue)
                end
            end
        elseif AutoReel.CurrentValue then
            local Bar = ReelUI:FindFirstChild("bar")
            if not Bar then
                continue
            end
            local PlayerBar = Bar:FindFirstChild("playerbar")
            local TargetBar = Bar:FindFirstChild("fish")
            while Bar and ReelUI:IsDescendantOf(LocalPlayer.PlayerGui) do
                RunService.RenderStepped:Wait()
                local UnfilteredTargetPosition = PlayerBar.Position:Lerp(TargetBar.Position, 0.7)
                local TargetPosition = UDim2.fromScale(
                    math.clamp(UnfilteredTargetPosition.X.Scale, 0.15, 0.85),
                    UnfilteredTargetPosition.Y.Scale
                )
                PlayerBar.Position = TargetPosition
            end
        end
    end
end)

local AutoCastCoroutine = coroutine.create(function()
    local LastCastAttempt = 0
    while task.wait(0.5) do
        if AutoCast.CurrentValue then
            pcall(function()
                if not CurrentTool then
                    return
                end
                local Values = CurrentTool:FindFirstChild("values")
                if CurrentTool and Values then
                    local Events = CurrentTool:FindFirstChild("events")
                    if Values:FindFirstChild("bite") and Values.bite.Value == true and Values.casted.Value == true then
                        if (not LocalPlayer.PlayerGui:FindFirstChild("reel")) and tick() - LastCastAttempt > 5 then
                            ResetTool()
                        end
                    end
                    if Utils.CountInstances(LocalPlayer.PlayerGui, "reel") > 1 then
                        ResetTool()
                        for _, Child in next, LocalPlayer.PlayerGui:GetChildren() do
                            if Child.Name == "reel" then
                                Child:Destroy()
                            end
                        end
                    end
                    if Values.casted.Value == false then
                        LastCastAttempt = tick()
                        local AnimationFolder = ReplicatedStorage:WaitForChild("resources"):WaitForChild("animations")
                        local CastAnimation = LocalPlayer.Character:FindFirstChild("Humanoid"):LoadAnimation(AnimationFolder.fishing.throw)
                        CastAnimation.Priority = Enum.AnimationPriority.Action3
                        CastAnimation:Play()
                        Events.cast:FireServer(100, 1)
                        CastAnimation.Stopped:Once(function()
                            CastAnimation:Destroy()
                            local WaitingAnimation = LocalPlayer.Character:FindFirstChild("Humanoid"):LoadAnimation(AnimationFolder.fishing.waiting)
                            WaitingAnimation.Priority = Enum.AnimationPriority.Action3
                            WaitingAnimation:Play()
                            local UnequippedLoop, CastConnection
                            CastConnection = Values.casted.Changed:Once(function()
                                WaitingAnimation:Stop()
                                WaitingAnimation:Destroy()
                                coroutine.close(UnequippedLoop)
                            end)
                            UnequippedLoop = coroutine.create(function()
                                repeat
                                    task.wait()
                                until not CurrentTool
                                WaitingAnimation:Stop()
                                WaitingAnimation:Destroy()
                                CastConnection:Disconnect()
                            end)
                            coroutine.resume(UnequippedLoop)
                        end)
                    end
                end
            end)
        end
    end
end)

local ShopUpdateCoroutine = coroutine.create(function()
    while task.wait(1) do
        if AutoSell.CurrentValue then
            Remotes.SellAll:InvokeServer()
        end
        Utils.UpdateShopDropdown()
    end
end)

-- Helper function to reset tool
local function ResetTool()
    if CurrentTool then
        local ToolCache = LocalPlayer.Character:FindFirstChildOfClass("Tool")
        if CurrentTool then
            if State.LastToolReset + State.ToolResetCooldown < os.clock() then
                State.LastToolReset = os.clock()
                LocalPlayer.Character.Humanoid:UnequipTools()
                task.wait()
                ToolCache.Parent = LocalPlayer.Character
            end
        end
    end
end

-- Connections from the original script
Collect(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Camera = workspace.CurrentCamera
end))

Collect(Interface.PlayerData.Boats.AncestryChanged:Connect(Utils.BoatsChanged))

Collect(workspace.active.ChildAdded:Connect(function(Child)
    if Child:IsA("Model") then
        local Fish = Child:WaitForChild("Fish", 1)
        if Fish and DestroyFish.CurrentValue then
            task.wait()
            Child:Destroy()
        end
    end
end))

Collect(Interface.Inventory:GetPropertyChangedSignal("Visible"):Connect(function()
    if DisableInventory.CurrentValue and Interface.Inventory.Visible then
        task.wait()
        Interface.Inventory.Visible = false
    end
end))

Collect(LocalPlayer.CharacterAdded:Connect(Utils.CharacterAdded))

Collect(RunService.RenderStepped:Connect(function()
    if DisableInventory.CurrentValue then
        local Inventory = Interface.Inventory
        if Inventory and Inventory.Visible then
            Inventory.Visible = false
            StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
        end
    end
    if SpamTool.CurrentValue and CurrentTool then
        for i = 20, 1, -1 do
            CurrentTool:Activate()
        end
    end
    UserInputService.MouseIconEnabled = not Toggles.ShowCustomCursor or not Window:IsVisible()
    if NoLocationCC.CurrentValue then
        Utils.ToggleLocationCC(false)
    else
        Utils.ToggleLocationCC(true)
    end
    if Rainbow.CurrentValue then
        -- Rayfield doesn't natively support rainbow UI; notify user
        Rayfield:Notify({
            Title = "Sasware",
            Content = "Rainbow UI not supported in Rayfield. Use default theme.",
            Duration = 3
        })
    end
end))

Collect(RunService.PostSimulation:Connect(function()
    if ZoneFish.CurrentValue then
        if State.GettingMeteor then
            return
        end
        for _, Part in next, LocalPlayer.Character:GetDescendants() do
            if Part:IsA("BasePart") then
                Part.CanTouch = false
                Part.AssemblyLinearVelocity = Vector3.zero
                Part.AssemblyAngularVelocity = Vector3.zero
            end
        end
        local Zone = FishingZones[ZoneFishDropdown.CurrentOption[1]]
        if Zone then
            local Origin = Zone:GetPivot()
            Utils.TP(Origin - Vector3.new(0, 20, 0))
            if CurrentTool then
                local Bobber = CurrentTool:FindFirstChild("bobber")
                if Bobber then
                    local Rope = Bobber:FindFirstChildOfClass("RopeConstraint")
                    if Rope then
                        Rope.Length = 9e9
                    end
                    Bobber:PivotTo(Origin)
                end
            end
        end
    elseif InstantBob.CurrentValue and CurrentTool then
        local Bobber = CurrentTool:FindFirstChild("bobber")
        if Bobber then
            local Params = RaycastParams.new()
            Params.FilterType = Enum.RaycastFilterType.Include
            Params.FilterDescendantsInstances = { workspace.Terrain }
            local RaycastResult = workspace:Raycast(Bobber.Position, -Vector3.yAxis * 100, Params)
            if RaycastResult and RaycastResult.Instance:IsA("Terrain") then
                Bobber:PivotTo(CFrame.new(RaycastResult.Position))
            end
        end
    end
end))

-- Hook logic for PerfectCast and PerfectReel
local oldnamecall
if hookmetamethod then
    oldnamecall = hookmetamethod(game, "__namecall", function(...)
        if not Unloaded then
            if not checkcaller() then
                local Method = getnamecallmethod()
                local Args = { ... }
                local self = table.remove(Args, 1)
                if Method == "FireServer" then
                    if self == Remotes.ReelFinished and PerfectReel.CurrentValue then
                        Args[1] = 100
                        Args[2] = true
                    elseif tostring(self) == "cast" and PerfectCast.CurrentValue then
                        Args[1] = 100
                    end
                    return oldnamecall(self, unpack(Args))
                end
            end
        end
        return oldnamecall(...)
    end)
end

-- Start coroutines
coroutine.resume(ServerStressCoroutine)
coroutine.resume(AutoClickCoroutine)
coroutine.resume(AutoReelCoroutine)
coroutine.resume(AutoCastCoroutine)
coroutine.resume(ShopUpdateCoroutine)
Collect(ServerStressCoroutine)
Collect(AutoClickCoroutine)
Collect(AutoReelCoroutine)
Collect(AutoCastCoroutine)
Collect(ShopUpdateCoroutine)

-- Initialize
Utils.BoatsChanged()
if LocalPlayer.Character then
    Utils.CharacterAdded(LocalPlayer.Character)
end
Utils.GameNotify("Sasware [Fisch] loaded successfully!")
