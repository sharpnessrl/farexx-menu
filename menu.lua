local USE_LOCAL = true
local ok, Rayfield = pcall(function()
    if USE_LOCAL then
        return loadstring(readfile("RayfieldGen2.lua"))()
    end
    return loadstring(game:HttpGet("https://sirius.menu/gen2"))()
end)
if not ok then return end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local LP = Players.LocalPlayer
local Character, Humanoid, RootPart
local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local ICONS = {
    home = 80387863064905,
    shield = 129180860773723,
    speed = 100604009889706,
    jump = 88738500661569,
    eye = 108115485663409,
    gear = 125823673784681,
    star = 91452555903853,
    close = 83277910885129,
    spark = 125626312718314,
    user = 80387863064905,
}

local ALL_GEARS = {"hook", "trowel", "speed", "gravity", "fusion", "hourglass", "cola", "banana", "bomb"}
local ActiveGears = {}
local SecretHighlights = {}

local S = {
    WalkSpeed = 16,
    JumpPower = 50,
    FOV = 70,
    GodMode = false,
    Freecam = false,
    AutoGear = true,
    Secrets = false,
    Fullbright = false,
    Theme = "amethyst",
}

local function updateChar(char)
    Character = char
    Humanoid = char:WaitForChild("Humanoid")
    RootPart = char:WaitForChild("HumanoidRootPart")
end
if LP.Character then updateChar(LP.Character) end

local Cnx = {}
local godToken = 0

local function disc(n)
    if Cnx[n] then
        Cnx[n]:Disconnect()
        Cnx[n] = nil
    end
end

local function setGodMode(state)
    S.GodMode = state == true
    godToken += 1
    local token = godToken
    disc("God")
    if not S.GodMode then return end
    Cnx.God = RunService.Heartbeat:Connect(function()
        if token ~= godToken or not S.GodMode then return end
        if Humanoid and Humanoid.Health < Humanoid.MaxHealth then
            Humanoid.Health = Humanoid.MaxHealth
        end
    end)
    task.spawn(function()
        while token == godToken and S.GodMode do
            if RootPart then
                for _, p in pairs(Workspace:GetPartBoundsInRadius(RootPart.Position, 100)) do
                    local t = p:FindFirstChildOfClass("TouchTransmitter")
                    if t then pcall(function() t:Destroy() end) end
                end
            end
            task.wait(2)
        end
    end)
end

local function applyMove()
    if Humanoid then
        Humanoid.WalkSpeed = S.WalkSpeed
        Humanoid.JumpPower = S.JumpPower
        pcall(function() Humanoid.JumpHeight = S.JumpPower / 2.5 end)
    end
end

local function setFOV(v)
    S.FOV = v
    Workspace.CurrentCamera.FieldOfView = v
end

local fPos, fYaw, fPitch = Vector3.zero, 0, 0
local function setFreecam(state)
    S.Freecam = state == true
    disc("FC")
    disc("FCi")
    if S.Freecam and not IS_MOBILE then
        local cam = Workspace.CurrentCamera
        fPos = cam.CFrame.Position
        fYaw, fPitch = 0, 0
        cam.CameraType = Enum.CameraType.Scriptable
        UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
        Cnx.FC = RunService.RenderStepped:Connect(function(dt)
            if not S.Freecam then return end
            local m = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then m += Vector3.new(0, 0, -1) end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then m += Vector3.new(0, 0, 1) end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then m += Vector3.new(-1, 0, 0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then m += Vector3.new(1, 0, 0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.E) then m += Vector3.new(0, 1, 0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.Q) then m += Vector3.new(0, -1, 0) end
            local cf = CFrame.new(fPos) * CFrame.Angles(0, fYaw, 0) * CFrame.Angles(fPitch, 0, 0)
            fPos += cf:VectorToWorldSpace(m * 100 * dt)
            cam.CFrame = CFrame.new(fPos) * CFrame.Angles(0, fYaw, 0) * CFrame.Angles(fPitch, 0, 0)
        end)
        Cnx.FCi = UserInputService.InputChanged:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseMovement then
                fYaw -= i.Delta.X * 0.003
                fPitch = math.clamp(fPitch - i.Delta.Y * 0.003, -1.4, 1.4)
            end
        end)
    else
        Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
        UserInputService.MouseBehavior = Enum.MouseBehavior.Default
    end
end

local function giveGear(name)
    local bag = LP:FindFirstChild("Backpack")
    if not bag then return false end
    pcall(function()
        local r = ReplicatedStorage:FindFirstChild("Remotes")
        if r and r:FindFirstChild("Economy") then
            local b = r.Economy:FindFirstChild("buyShopItem")
            if b and b:IsA("RemoteFunction") then
                b:InvokeServer(name)
                b:InvokeServer("gear", name)
            end
        end
    end)
    local a = ReplicatedStorage:FindFirstChild("Assets")
    if a and a:FindFirstChild("Gear") then
        local t = a.Gear:FindFirstChild(name)
        if t then
            t:Clone().Parent = bag
            ActiveGears[name] = true
            return true
        end
    end
    for _, v in pairs(ReplicatedStorage:GetDescendants()) do
        if (v:IsA("Tool") or v:IsA("HopperBin")) and v.Name:lower() == name:lower() then
            v:Clone().Parent = bag
            ActiveGears[name] = true
            return true
        end
    end
    return false
end

local function removeGear(name)
    ActiveGears[name] = nil
    local function wipe(c)
        if not c then return end
        for _, v in pairs(c:GetChildren()) do
            if (v:IsA("Tool") or v:IsA("HopperBin")) and v.Name:lower() == name:lower() then
                v:Destroy()
            end
        end
    end
    wipe(LP:FindFirstChild("Backpack"))
    if Character then wipe(Character) end
end

local function removeAllGears()
    for _, g in ipairs(ALL_GEARS) do removeGear(g) end
    table.clear(ActiveGears)
end

local function restoreGears()
    if not S.AutoGear then return end
    task.wait(0.45)
    for name, on in pairs(ActiveGears) do
        if on then
            giveGear(name)
            task.wait(0.05)
        end
    end
end

local function clearSecrets()
    for _, h in pairs(SecretHighlights) do
        pcall(function() h:Destroy() end)
    end
    table.clear(SecretHighlights)
end

local function isSecretName(n)
    n = n:lower()
    return n:find("secret", 1, true)
        or n:find("hidden", 1, true)
        or n:find("bonus", 1, true)
        or n:find("private", 1, true)
        or n:find("rare", 1, true)
end

local function setSecrets(state)
    S.Secrets = state == true
    clearSecrets()
    if not S.Secrets then return end
    for _, v in pairs(Workspace:GetDescendants()) do
        if v:IsA("BasePart") and isSecretName(v.Name) then
            local h = Instance.new("Highlight")
            h.Name = "SharpnessSecret"
            h.Adornee = v
            h.FillColor = Color3.fromRGB(180, 80, 255)
            h.OutlineColor = Color3.fromRGB(255, 220, 120)
            h.FillTransparency = 0.55
            h.OutlineTransparency = 0
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.Parent = v
            table.insert(SecretHighlights, h)
        elseif (v:IsA("Model") or v:IsA("Folder")) and isSecretName(v.Name) then
            local part = v:FindFirstChildWhichIsA("BasePart", true)
            if part then
                local h = Instance.new("Highlight")
                h.Name = "SharpnessSecret"
                h.Adornee = v
                h.FillColor = Color3.fromRGB(180, 80, 255)
                h.OutlineColor = Color3.fromRGB(255, 220, 120)
                h.FillTransparency = 0.6
                h.OutlineTransparency = 0
                h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                h.Parent = v
                table.insert(SecretHighlights, h)
            end
        end
    end
end

local oldAmbient, oldOutdoor, oldBrightness
local function setFullbright(state)
    S.Fullbright = state == true
    if S.Fullbright then
        oldAmbient = Lighting.Ambient
        oldOutdoor = Lighting.OutdoorAmbient
        oldBrightness = Lighting.Brightness
        Lighting.Ambient = Color3.new(1, 1, 1)
        Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
        Lighting.Brightness = 2
        disc("FB")
        Cnx.FB = RunService.RenderStepped:Connect(function()
            if not S.Fullbright then return end
            Lighting.Ambient = Color3.new(1, 1, 1)
            Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
            Lighting.Brightness = 2
        end)
    else
        disc("FB")
        if oldAmbient then Lighting.Ambient = oldAmbient end
        if oldOutdoor then Lighting.OutdoorAmbient = oldOutdoor end
        if oldBrightness then Lighting.Brightness = oldBrightness end
    end
end

local function applySkinByName(username)
    username = tostring(username or ""):gsub("%s+", "")
    if username == "" then return false, "empty" end
    local uid
    local ok1, err1 = pcall(function()
        uid = Players:GetUserIdFromNameAsync(username)
    end)
    if not ok1 or not uid then return false, "user" end
    local desc
    local ok2 = pcall(function()
        desc = Players:GetHumanoidDescriptionFromUserIdAsync(uid)
    end)
    if not ok2 or not desc or not Humanoid then return false, "desc" end
    local ok3 = pcall(function()
        Humanoid:ApplyDescription(desc)
    end)
    return ok3, ok3 and "ok" or "apply"
end

local function pulseFOV()
    local cam = Workspace.CurrentCamera
    local base = S.FOV
    task.spawn(function()
        for i = 1, 14 do
            cam.FieldOfView = base + math.sin(i / 14 * math.pi) * 8
            task.wait(0.025)
        end
        cam.FieldOfView = base
    end)
end

local function saveTheme(name)
    S.Theme = name
    pcall(function()
        writefile("SharpnessTheme.txt", name)
    end)
end

local function loadTheme()
    local n = "amethyst"
    pcall(function()
        if isfile("SharpnessTheme.txt") then
            n = readfile("SharpnessTheme.txt")
        end
    end)
    return n
end

LP.CharacterAdded:Connect(function(char)
    updateChar(char)
    task.defer(function()
        applyMove()
        restoreGears()
        if S.GodMode then setGodMode(true) end
    end)
end)

local savedTheme = loadTheme()

local Window = Rayfield:CreateWindow({
    name = "Sharpness Menu",
    subtitle = IS_MOBILE and "Mobile • Tower of Hell" or "Premium • Tower of Hell",
    sidebarLayout = true,
    theme = savedTheme,
    icon = ICONS.spark,
    showName = "Sharpness • " .. LP.DisplayName,
    showIcon = "rbxthumb://type=AvatarHeadShot&id=" .. LP.UserId .. "&w=48&h=48",
    showIconOnly = false,
    configuration = {autoSave = true, autoLoad = true, fileName = "SharpnessMenu"},
})

pcall(function()
    Window:CreateTag({text = "SHARP", color = Color3.fromRGB(180, 90, 255)})
    Window:CreateTag({text = IS_MOBILE and "MOBILE" or "PC", color = Color3.fromRGB(120, 140, 255)})
end)

task.spawn(function()
    pulseFOV()
    pcall(function()
        Window:Toast({
            title = "Sharpness Menu",
            subtitle = "Hey, " .. LP.DisplayName,
            avatar = LP.UserId,
            duration = 3.2,
            position = "Top",
        })
    end)
    task.wait(0.35)
    Window:Notify({title = "Sharpness", content = "All systems online", icon = ICONS.spark, duration = 2})
end)

local Main = Window:CreateTab({name = "Main", icon = ICONS.home})
Main:CreateSection({name = "Protection", icon = ICONS.shield})
Main:CreateToggle({
    name = "God Mode",
    icon = ICONS.shield,
    description = "Fixed on/off",
    callback = function(v)
        setGodMode(v)
        Window:Notify({title = "God Mode", content = S.GodMode and "ON" or "OFF", icon = ICONS.shield, duration = 1.2})
    end,
})
Main:CreateButton({
    name = "Disable Fog",
    icon = ICONS.eye,
    callback = function()
        Lighting.FogEnd = 1e6
        Lighting.FogStart = 1e6
        Window:Notify({title = "Fog", content = "Cleared", duration = 1.2})
    end,
})
Main:CreateSection({name = "Movement", icon = ICONS.speed})
Main:CreateSlider({
    name = "WalkSpeed",
    icon = ICONS.speed,
    range = {16, 250},
    value = 16,
    callback = function(v) S.WalkSpeed = v applyMove() end,
})
Main:CreateSlider({
    name = "JumpPower",
    icon = ICONS.jump,
    range = {50, 400},
    value = 50,
    callback = function(v) S.JumpPower = v applyMove() end,
})

local Vis = Window:CreateTab({name = "Visuals", icon = ICONS.eye})
Vis:CreateSlider({
    name = "FOV",
    icon = ICONS.eye,
    range = {30, 120},
    value = 70,
    suffix = "°",
    callback = setFOV,
})
Vis:CreateToggle({
    name = "Secret Levels ESP",
    icon = ICONS.star,
    description = "Highlight secret/hidden parts",
    callback = function(v)
        setSecrets(v)
        Window:Notify({title = "Secrets", content = v and ("Found " .. #SecretHighlights) or "OFF", duration = 1.5})
    end,
})
Vis:CreateToggle({
    name = "Fullbright",
    icon = ICONS.spark,
    callback = function(v) setFullbright(v) end,
})
if not IS_MOBILE then
    Vis:CreateToggle({
        name = "Freecam",
        icon = ICONS.star,
        callback = function(v) setFreecam(v) end,
    })
end

Vis:CreateSection({name = "Menu Themes", icon = ICONS.spark})
local themeList = {"default", "amethyst", "cobalt", "ember", "frost", "rose"}
for _, th in ipairs(themeList) do
    Vis:CreateButton({
        name = th,
        icon = ICONS.spark,
        callback = function()
            pcall(function() Window:ChangeTheme(th) end)
            saveTheme(th)
            pulseFOV()
            Window:Notify({title = "Theme", content = th .. " saved", duration = 1.2})
        end,
    })
end

local Gear = Window:CreateTab({name = "Gears", icon = ICONS.gear})
Gear:CreateToggle({
    name = "Auto restore after death",
    icon = ICONS.spark,
    value = true,
    callback = function(v) S.AutoGear = v end,
})
Gear:CreateSection({name = "Give", icon = ICONS.gear})
for _, g in ipairs(ALL_GEARS) do
    Gear:CreateButton({
        name = "Give " .. g,
        icon = ICONS.gear,
        callback = function()
            Window:Notify({title = "Give", content = giveGear(g) and g or ("fail " .. g), duration = 1.2})
        end,
    })
end
Gear:CreateButton({
    name = "Give ALL",
    icon = ICONS.spark,
    callback = function()
        for _, g in ipairs(ALL_GEARS) do giveGear(g) task.wait(0.03) end
        Window:Notify({title = "Gears", content = "All given", duration = 1.5})
    end,
})
Gear:CreateSection({name = "Remove", icon = ICONS.close})
for _, g in ipairs(ALL_GEARS) do
    Gear:CreateButton({
        name = "Remove " .. g,
        icon = ICONS.close,
        callback = function()
            removeGear(g)
            Window:Notify({title = "Remove", content = g, duration = 1.2})
        end,
    })
end
Gear:CreateButton({
    name = "Remove ALL",
    icon = ICONS.close,
    callback = function()
        removeAllGears()
        Window:Notify({title = "Gears", content = "Cleared", duration = 1.5})
    end,
})

local Skin = Window:CreateTab({name = "Skin", icon = ICONS.user})
Skin:CreateSection({name = "Copy player skin", icon = ICONS.user})
local skinName = LP.Name
Skin:CreateInput({
    name = "Username",
    icon = ICONS.user,
    placeholder = "Roblox username",
    value = "",
    callback = function(t) skinName = t end,
})
Skin:CreateButton({
    name = "Apply Skin",
    icon = ICONS.spark,
    description = "Looks like this player (client)",
    callback = function()
        local ok, why = applySkinByName(skinName)
        Window:Notify({
            title = "Skin",
            content = ok and ("Applied " .. skinName) or ("Fail: " .. tostring(why)),
            duration = 2,
        })
        if ok then pulseFOV() end
    end,
})
Skin:CreateButton({
    name = "Reset My Skin",
    icon = ICONS.close,
    callback = function()
        local ok = applySkinByName(LP.Name)
        Window:Notify({title = "Skin", content = ok and "Reset" or "Fail", duration = 1.5})
    end,
})

local Binds = Window:CreateTab({name = "Binds", icon = ICONS.star})
Binds:CreateSection({name = "Main", icon = ICONS.star})
Binds:CreateKeybind({
    name = "Toggle God Mode",
    icon = ICONS.shield,
    value = Enum.KeyCode.G,
    callback = function()
        setGodMode(not S.GodMode)
        Window:Notify({title = "God Mode", content = S.GodMode and "ON" or "OFF", duration = 1})
    end,
})
Binds:CreateKeybind({
    name = "Disable Fog",
    icon = ICONS.eye,
    value = Enum.KeyCode.F,
    callback = function()
        Lighting.FogEnd = 1e6
        Lighting.FogStart = 1e6
    end,
})
Binds:CreateKeybind({
    name = "Toggle Secrets ESP",
    icon = ICONS.star,
    value = Enum.KeyCode.H,
    callback = function()
        setSecrets(not S.Secrets)
        Window:Notify({title = "Secrets", content = S.Secrets and "ON" or "OFF", duration = 1})
    end,
})
Binds:CreateKeybind({
    name = "Toggle Fullbright",
    icon = ICONS.spark,
    value = Enum.KeyCode.L,
    callback = function()
        setFullbright(not S.Fullbright)
    end,
})
if not IS_MOBILE then
    Binds:CreateKeybind({
        name = "Toggle Freecam",
        icon = ICONS.star,
        value = Enum.KeyCode.V,
        callback = function() setFreecam(not S.Freecam) end,
    })
end

Binds:CreateSection({name = "Gears", icon = ICONS.gear})
Binds:CreateKeybind({
    name = "Give ALL",
    icon = ICONS.gear,
    value = Enum.KeyCode.B,
    callback = function()
        for _, g in ipairs(ALL_GEARS) do giveGear(g) task.wait(0.03) end
        Window:Notify({title = "Gears", content = "All given", duration = 1.2})
    end,
})
Binds:CreateKeybind({
    name = "Remove ALL",
    icon = ICONS.close,
    value = Enum.KeyCode.N,
    callback = function()
        removeAllGears()
        Window:Notify({title = "Gears", content = "Cleared", duration = 1.2})
    end,
})
Binds:CreateKeybind({
    name = "Give hook",
    icon = ICONS.gear,
    value = Enum.KeyCode.One,
    callback = function() giveGear("hook") end,
})
Binds:CreateKeybind({
    name = "Give trowel",
    icon = ICONS.gear,
    value = Enum.KeyCode.Two,
    callback = function() giveGear("trowel") end,
})
Binds:CreateKeybind({
    name = "Give speed",
    icon = ICONS.gear,
    value = Enum.KeyCode.Three,
    callback = function() giveGear("speed") end,
})
Binds:CreateKeybind({
    name = "Give gravity",
    icon = ICONS.gear,
    value = Enum.KeyCode.Four,
    callback = function() giveGear("gravity") end,
})
Binds:CreateKeybind({
    name = "Give fusion",
    icon = ICONS.gear,
    value = Enum.KeyCode.Five,
    callback = function() giveGear("fusion") end,
})
Binds:CreateKeybind({
    name = "Give hourglass",
    icon = ICONS.gear,
    value = Enum.KeyCode.Six,
    callback = function() giveGear("hourglass") end,
})
Binds:CreateKeybind({
    name = "Rejoin",
    icon = ICONS.jump,
    value = Enum.KeyCode.R,
    callback = function()
        TeleportService:Teleport(game.PlaceId, LP)
    end,
})

local Misc = Window:CreateTab({name = "Misc", icon = ICONS.user})
Misc:CreateButton({
    name = "Show Avatar",
    icon = ICONS.user,
    callback = function()
        pcall(function()
            Window:Toast({title = LP.DisplayName, subtitle = "@" .. LP.Name, avatar = LP.UserId, duration = 4, position = "Top"})
        end)
        pulseFOV()
    end,
})
Misc:CreateButton({
    name = "Rejoin",
    icon = ICONS.jump,
    callback = function()
        TeleportService:Teleport(game.PlaceId, LP)
    end,
})
Misc:CreateButton({
    name = "Unload Sharpness",
    icon = ICONS.close,
    callback = function()
        setGodMode(false)
        setFreecam(false)
        setSecrets(false)
        setFullbright(false)
        Window:Unload()
    end,
})

applyMove()
setFOV(70)
pcall(function() Window:ChangeTheme(savedTheme) end)