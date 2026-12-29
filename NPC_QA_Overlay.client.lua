-- RobloxScripts: NPC-only QA overlay
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
-- In your own Studio experience, tag test NPC Models with the CollectionService tag "DebugNPC".
-- This tool does not target, track, or display other players.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local enabled = false
local tracked = {}

local gui = Instance.new("ScreenGui")
gui.Name = "NPCQAOverlay"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local toggle = Instance.new("TextButton")
toggle.Name = "Toggle"
toggle.Size = UDim2.fromOffset(150, 42)
toggle.Position = UDim2.new(0, 16, 0.65, 0)
toggle.BackgroundColor3 = Color3.fromRGB(35, 38, 48)
toggle.TextColor3 = Color3.new(1, 1, 1)
toggle.TextScaled = true
toggle.Font = Enum.Font.GothamBold
toggle.Text = "NPC QA: OFF"
toggle.Parent = gui

local function removeMarker(model)
    local marker = tracked[model]
    if marker then
        marker:Destroy()
        tracked[model] = nil
    end
end

local function addMarker(model)
    if not model:IsA("Model") or tracked[model] then return end
    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
    if not root then return end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "NPCQAMarker"
    billboard.Adornee = root
    billboard.Size = UDim2.fromOffset(180, 42)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.Enabled = enabled
    billboard.Parent = gui

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.TextColor3 = Color3.fromRGB(120, 220, 255)
    label.TextStrokeTransparency = 0.35
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.Text = model.Name
    label.Parent = billboard

    tracked[model] = billboard
end

local function refresh()
    for _, model in ipairs(CollectionService:GetTagged("DebugNPC")) do
        addMarker(model)
    end
    for model, marker in pairs(tracked) do
        if not model.Parent or not CollectionService:HasTag(model, "DebugNPC") then
            removeMarker(model)
        else
            marker.Enabled = enabled
        end
    end
end

toggle.Activated:Connect(function()
    enabled = not enabled
    toggle.Text = enabled and "NPC QA: ON" or "NPC QA: OFF"
    toggle.BackgroundColor3 = enabled and Color3.fromRGB(25, 105, 75) or Color3.fromRGB(35, 38, 48)
    refresh()
end)

CollectionService:GetInstanceAddedSignal("DebugNPC"):Connect(function(model)
    addMarker(model)
end)

CollectionService:GetInstanceRemovedSignal("DebugNPC"):Connect(function(model)
    removeMarker(model)
end)

player.CharacterAdded:Connect(function()
    task.wait(1)
    refresh()
end)

refresh()
