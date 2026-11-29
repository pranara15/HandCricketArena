--[[
    NotificationController.client.lua
    ══════════════════════════════════════════════════════════════════
    Toast notification system.

    Listens for:
      • RemoteEvent NotificationPush (server → client)
      • SignalBus "PushNotification" (client-local notifications)

    Each notification:
      • Slides up from the bottom of the screen
      • Auto-dismisses after config.Duration seconds (default 4s)
      • Can be dismissed by clicking
      • Shows Icon, Title, and optional Body text

    Max 4 toasts displayed simultaneously — oldest is removed first.

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > NotificationController
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LocalPlayer = Players.LocalPlayer
local GUI         = LocalPlayer.PlayerGui

local NotificationController = {}

local MAX_TOASTS    = 4
local _toastQueue   = {}  -- active toast frames

-- ─── Build a single toast frame ───────────────────────────────────────────────
local function createToast(container, data)
    local DURATION = data.Duration or 4

    local toast = Instance.new("Frame")
    toast.Name  = "Toast"
    toast.Size  = UDim2.new(1, 0, 0, 70)
    toast.BackgroundColor3 = data.Color or Color3.fromRGB(12, 20, 55)
    toast.BackgroundTransparency = 0.1
    toast.BorderSizePixel = 0
    toast.ClipsDescendants = true
    toast.LayoutOrder = #_toastQueue + 1
    toast.Parent = container

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = toast

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 215, 0)
    stroke.Thickness = 1.5
    stroke.Transparency = 0.3
    stroke.Parent = toast

    -- Icon
    local icon = Instance.new("TextLabel")
    icon.Size = UDim2.new(0, 50, 1, 0)
    icon.BackgroundTransparency = 1
    icon.Text = data.Icon or "🏏"
    icon.Font = Enum.Font.GothamBold
    icon.TextScaled = true
    icon.Parent = toast

    -- Title
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -60, 0.5, 0)
    title.Position = UDim2.new(0, 54, 0, 4)
    title.BackgroundTransparency = 1
    title.Text = data.Title or "Notification"
    title.TextColor3 = Color3.fromRGB(255, 215, 0)
    title.Font = Enum.Font.GothamBold
    title.TextScaled = true
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = toast

    -- Body
    if data.Body then
        local body = Instance.new("TextLabel")
        body.Size = UDim2.new(1, -60, 0.45, 0)
        body.Position = UDim2.new(0, 54, 0.5, 0)
        body.BackgroundTransparency = 1
        body.Text = data.Body
        body.TextColor3 = Color3.fromRGB(200, 200, 200)
        body.Font = Enum.Font.Gotham
        body.TextScaled = true
        body.TextXAlignment = Enum.TextXAlignment.Left
        body.TextWrapped = true
        body.Parent = toast
    end

    -- Slide in
    toast.Position = UDim2.new(0, 0, 0, 80)
    TweenService:Create(toast, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.new(0, 0, 0, 0),
    }):Play()

    -- Progress bar
    local progressBg = Instance.new("Frame")
    progressBg.Size = UDim2.new(1, 0, 0, 3)
    progressBg.Position = UDim2.new(0, 0, 1, -3)
    progressBg.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
    progressBg.BorderSizePixel = 0
    progressBg.Parent = toast

    TweenService:Create(progressBg, TweenInfo.new(DURATION, Enum.EasingStyle.Linear), {
        Size = UDim2.new(0, 0, 0, 3)
    }):Play()

    -- Click to dismiss
    toast.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dismissToast(toast)
        end
    end)

    -- Auto-dismiss
    task.delay(DURATION, function()
        dismissToast(toast)
    end)

    _toastQueue[#_toastQueue + 1] = toast
    return toast
end

function dismissToast(toast)
    if not toast or not toast.Parent then return end
    -- Remove from queue
    for i, t in ipairs(_toastQueue) do
        if t == toast then
            table.remove(_toastQueue, i)
            break
        end
    end
    -- Slide out
    local tween = TweenService:Create(toast,
        TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
        { Position = UDim2.new(0, 380, 0, 0), BackgroundTransparency = 1 })
    tween:Play()
    tween.Completed:Connect(function()
        toast:Destroy()
    end)
end

-- ─── Internal Push Handler ────────────────────────────────────────────────────
local function pushNotification(data)
    local container = GUI:FindFirstChild("NotificationFrame")
    if not container then return end
    local cont2 = container:FindFirstChild("Container")
    if not cont2 then return end

    -- Enforce max toast limit
    while #_toastQueue >= MAX_TOASTS do
        dismissToast(_toastQueue[1])
        task.wait()
    end

    createToast(cont2, data)
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function NotificationController.init()
    -- Server-pushed notifications
    local Remotes  = ReplicatedStorage:WaitForChild("Remotes", 15)
    local Events   = Remotes:WaitForChild("Events", 10)
    local notifyRE = Events:WaitForChild(Enums.RemoteEvent.NotificationPush, 10) :: RemoteEvent

    notifyRE.OnClientEvent:Connect(function(data)
        pushNotification(data)
    end)

    -- Client-local notifications (from other controllers)
    SignalBus:Connect("PushNotification", function(data)
        pushNotification(data)
    end)

    print("[NotificationController] Initialised.")
end

--- Push a notification programmatically from any client module.
---@param data table { Title, Body?, Icon?, Duration?, Color? }
function NotificationController.push(data)
    pushNotification(data)
end

return NotificationController
