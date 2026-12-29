-- Neverlose NPC Game Integration
-- Place as a LocalScript in StarterPlayer > StarterPlayerScripts.
-- This is for NPCs in your own Roblox experience only.
-- Tag NPC Models with CollectionService tag "DebugNPC".
-- No Players service targeting, player ESP, exploit loader, or executor APIs.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local CONFIG = {
    NpcMarkers = true,
    AimEnabled = false,
    RequireLineOfSight = true,
    AimFov = 180,
    AimResponse = 9,
    TargetPart = "HumanoidRootPart",
    NpcTag = "DebugNPC",
}

local tracked = {}
local aimHeld = false
local menuOpen = true
local connections = {}

local gui = Instance.new("ScreenGui")
gui.Name = "NeverloseNpcGameUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function make(className, props, parent)
    local object = Instance.new(className)
    for key, value in pairs(props) do object[key] = value end
    object.Parent = parent
    return object
end

local function corner(object, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius)}, object)
end

local panel = make("Frame", {
    Name = "Panel",
    Size = UDim2.fromOffset(260, 236),
    Position = UDim2.new(0, 18, 0.5, -118),
    BackgroundColor3 = Color3.fromRGB(20, 23, 31),
    BorderSizePixel = 0,
}, gui)
corner(panel, 12)
make("UIStroke", {Color = Color3.fromRGB(75, 95, 150), Transparency = 0.35}, panel)

make("TextLabel", {
    Size = UDim2.new(1, -24, 0, 34),
    Position = UDim2.fromOffset(12, 8),
    BackgroundTransparency = 1,
    Text = "NEVERLOSE  /  NPC TOOLS",
    TextColor3 = Color3.fromRGB(205, 218, 255),
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local status = make("TextLabel", {
    Size = UDim2.new(1, -24, 0, 24),
    Position = UDim2.fromOffset(12, 42),
    BackgroundTransparency = 1,
    Text = "NPC tag: DebugNPC",
    TextColor3 = Color3.fromRGB(145, 155, 180),
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local function makeButton(text, y, callback)
    local button = make("TextButton", {
        Size = UDim2.new(1, -24, 0, 36),
        Position = UDim2.fromOffset(12, y),
        BackgroundColor3 = Color3.fromRGB(42, 49, 68),
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = Color3.fromRGB(235, 239, 255),
        Font = Enum.Font.GothamSemibold,
        TextSize = 12,
        AutoButtonColor = true,
    }, panel)
    corner(button, 8)
    button.Activated:Connect(callback)
    return button
end

local markerButton
local aimButton
local losButton

local function refreshButtons()
    markerButton.Text = "NPC HIGHLIGHT: " .. (CONFIG.NpcMarkers and "ON" or "OFF")
    aimButton.Text = "NPC AIM ASSIST: " .. (CONFIG.AimEnabled and "ON" or "OFF")
    losButton.Text = "LINE OF SIGHT: " .. (CONFIG.RequireLineOfSight and "ON" or "OFF")
end

markerButton = makeButton("", 76, function()
    CONFIG.NpcMarkers = not CONFIG.NpcMarkers
    refreshButtons()
end)
aimButton = makeButton("", 118, function()
    CONFIG.AimEnabled = not CONFIG.AimEnabled
    if not CONFIG.AimEnabled then aimHeld = false end
    refreshButtons()
end)
losButton = makeButton("", 160, function()
    CONFIG.RequireLineOfSight = not CONFIG.RequireLineOfSight
    refreshButtons()
end)

makeButton("CLOSE MENU  (RightShift)", 202, function()
    menuOpen = false
    panel.Visible = false
end)
refreshButtons()

local menuToggle = make("TextButton", {
    Name = "OpenMenu",
    Size = UDim2.fromOffset(52, 52),
    Position = UDim2.new(0, 14, 1, -72),
    BackgroundColor3 = Color3.fromRGB(52, 77, 145),
    BorderSizePixel = 0,
    Text = "NL",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 16,
}, gui)
corner(menuToggle, 26)
menuToggle.Activated:Connect(function()
    menuOpen = not menuOpen
    panel.Visible = menuOpen
end)

local aimHold = make("TextButton", {
    Name = "HoldAim",
    Size = UDim2.fromOffset(104, 54),
    Position = UDim2.new(1, -122, 1, -76),
    BackgroundColor3 = Color3.fromRGB(52, 77, 145),
    BorderSizePixel = 0,
    Text = "HOLD AIM",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    Visible = CONFIG.AimEnabled,
}, gui)
corner(aimHold, 12)

local function setAimHeld(value)
    aimHeld = value and CONFIG.AimEnabled
    aimHold.BackgroundColor3 = aimHeld and Color3.fromRGB(75, 110, 205)
        or Color3.fromRGB(52, 77, 145)
end

aimHold.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        setAimHeld(true)
    end
end)
aimHold.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        setAimHeld(false)
    end
end)

local function getNpcParts(model)
    if not model or not model:IsA("Model") then return nil end
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    local target = model:FindFirstChild(CONFIG.TargetPart)
        or model:FindFirstChild("Head")
        or model:FindFirstChild("HumanoidRootPart")
    if humanoid and humanoid.Health > 0 and target and target:IsA("BasePart") then
        return humanoid, target
    end
    return nil
end

local function removeNpc(model)
    local data = tracked[model]
    if not data then return end
    if data.highlight then data.highlight:Destroy() end
    if data.billboard then data.billboard:Destroy() end
    tracked[model] = nil
end

local function addNpc(model)
    if tracked[model] or not model:IsA("Model") then return end
    local humanoid, target = getNpcParts(model)
    if not humanoid then return end

    local highlight = make("Highlight", {
        Name = "NL_NpcHighlight",
        Adornee = model,
        DepthMode = Enum.HighlightDepthMode.Occluded,
        FillColor = Color3.fromRGB(85, 130, 255),
        OutlineColor = Color3.fromRGB(190, 210, 255),
        FillTransparency = 0.82,
        OutlineTransparency = 0.05,
        Enabled = CONFIG.NpcMarkers,
    }, model)

    local billboard = make("BillboardGui", {
        Name = "NL_NpcLabel",
        Adornee = target,
        Size = UDim2.fromOffset(150, 28),
        StudsOffset = Vector3.new(0, 2.8, 0),
        AlwaysOnTop = false,
        Enabled = CONFIG.NpcMarkers,
    }, gui)

    make("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = model.Name,
        TextColor3 = Color3.fromRGB(205, 220, 255),
        TextStrokeTransparency = 0.25,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
    }, billboard)

    tracked[model] = {humanoid = humanoid, target = target, highlight = highlight, billboard = billboard}
end

local function syncNpcs()
    for _, model in ipairs(CollectionService:GetTagged(CONFIG.NpcTag)) do
        addNpc(model)
    end
    for model in pairs(tracked) do
        if not model.Parent or not CollectionService:HasTag(model, CONFIG.NpcTag) then
            removeNpc(model)
        end
    end
end

local function visibleNpc(model, target)
    if not CONFIG.RequireLineOfSight then return true end
    local origin = camera.CFrame.Position
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {player.Character}
    params.IgnoreWater = true
    local result = Workspace:Raycast(origin, target.Position - origin, params)
    return result ~= nil and result.Instance:IsDescendantOf(model)
end

local function findBestNpc()
    if not camera then return nil end
    local center = camera.ViewportSize / 2
    local bestTarget, bestDistance = nil, CONFIG.AimFov

    for model, data in pairs(tracked) do
        if model.Parent and data.humanoid.Health > 0 and data.target.Parent then
            local point, onScreen = camera:WorldToViewportPoint(data.target.Position)
            if onScreen and point.Z > 0 then
                local distance = (Vector2.new(point.X, point.Y) - center).Magnitude
                if distance < bestDistance and visibleNpc(model, data.target) then
                    bestDistance = distance
                    bestTarget = data.target
                end
            end
        end
    end
    return bestTarget
end

local scanElapsed = 0
local renderName = "NeverloseNpcGameIntegration"
RunService:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value + 1, function(dt)
    camera = Workspace.CurrentCamera or camera
    scanElapsed += dt
    if scanElapsed >= 0.5 then
        scanElapsed = 0
        syncNpcs()
    end

    for model, data in pairs(tracked) do
        local alive = model.Parent and data.humanoid.Parent and data.humanoid.Health > 0
        if data.highlight then data.highlight.Enabled = alive and CONFIG.NpcMarkers or false end
        if data.billboard then data.billboard.Enabled = alive and CONFIG.NpcMarkers or false end
    end

    aimHold.Visible = CONFIG.AimEnabled and not menuOpen
    if CONFIG.AimEnabled and aimHeld and camera then
        local target = findBestNpc()
        if target then
            local desired = CFrame.lookAt(camera.CFrame.Position, target.Position)
            local alpha = 1 - math.exp(-CONFIG.AimResponse * dt)
            camera.CFrame = camera.CFrame:Lerp(desired, math.clamp(alpha, 0, 1))
        end
    end
end)

local inputBegan = UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        menuOpen = not menuOpen
        panel.Visible = menuOpen
    elseif input.UserInputType == Enum.UserInputType.MouseButton2 and CONFIG.AimEnabled then
        setAimHeld(true)
    end
end)
local inputEnded = UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        setAimHeld(false)
    end
end)

table.insert(connections, inputBegan)
table.insert(connections, inputEnded)

player.AncestryChanged:Connect(function(_, parent)
    if not parent then
        RunService:UnbindFromRenderStep(renderName)
        for _, connection in ipairs(connections) do connection:Disconnect() end
        for model in pairs(tracked) do removeNpc(model) end
        gui:Destroy()
    end
end)

syncNpcs()
print("[Neverlose NPC] Ready. Tag your NPC Models with CollectionService tag: " .. CONFIG.NpcTag)
