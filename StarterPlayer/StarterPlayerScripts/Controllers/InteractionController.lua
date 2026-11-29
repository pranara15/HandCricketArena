--[[
    InteractionController.client.lua
    ══════════════════════════════════════════════════════════════════
    Receives AreaEntered / AreaLeft events from the server and shows
    or hides the interaction prompt UI.

    When the player presses the Interact input while a prompt is shown,
    fires an InteractObject RemoteEvent to the server.

    Works with the server-side InteractionSystem which does the actual
    proximity detection (at 5 Hz to save server resources).

    Prompt UI is built and managed by this controller (a lightweight
    BillboardGui above the target part) — NOT through StarterGui so
    it can track world-space objects.

    Location in Studio: StarterPlayer > StarterPlayerScripts > Controllers > InteractionController
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local GameConfig  = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local Remotes     = ReplicatedStorage:WaitForChild("Remotes", 15)
local Events      = Remotes:WaitForChild("Events", 10)
local areaRE      = Events:WaitForChild(Enums.RemoteEvent.AreaEntered, 10) :: RemoteEvent
local interactRE  = Events:WaitForChild(Enums.RemoteEvent.InteractObject, 10) :: RemoteEvent

local LocalPlayer = Players.LocalPlayer

local InteractionController = {}

-- Current active prompt info
local _activeTag: string? = nil
local _promptGui: ScreenGui? = nil
local _promptFrame: Frame? = nil
local _promptLabel: TextLabel? = nil
local _promptIcon: TextLabel? = nil

-- ─── Build the Screen Prompt UI ───────────────────────────────────────────────
local function buildPromptGui()
    local sg              = Instance.new("ScreenGui")
    sg.Name               = "InteractionPrompt"
    sg.ResetOnSpawn       = false
    sg.ZIndexBehavior     = Enum.ZIndexBehavior.Sibling
    sg.IgnoreGuiInset     = true
    sg.Parent             = LocalPlayer.PlayerGui

    local frame           = Instance.new("Frame")
    frame.Name            = "PromptFrame"
    frame.AnchorPoint     = Vector2.new(0.5, 1)
    frame.Position        = UDim2.new(0.5, 0, 0.88, 0)
    frame.Size            = UDim2.new(0, 380, 0, 66)
    frame.BackgroundColor3 = Color3.fromRGB(8, 14, 40)
    frame.BackgroundTransparency = 0.15
    frame.BorderSizePixel = 0
    frame.Visible         = false   -- hidden initially
    frame.Parent          = sg

    local corner          = Instance.new("UICorner")
    corner.CornerRadius   = UDim.new(0, 14)
    corner.Parent         = frame

    local stroke          = Instance.new("UIStroke")
    stroke.Color          = Color3.fromRGB(255, 215, 0)
    stroke.Thickness      = 2
    stroke.Transparency   = 0.3
    stroke.Parent         = frame

    -- Icon
    local icon            = Instance.new("TextLabel")
    icon.Name             = "Icon"
    icon.Size             = UDim2.new(0, 50, 1, 0)
    icon.BackgroundTransparency = 1
    icon.Text             = "🏏"
    icon.Font             = Enum.Font.GothamBold
    icon.TextScaled       = true
    icon.Parent           = frame

    -- Key badge [E]
    local keyBadge        = Instance.new("TextLabel")
    keyBadge.Name         = "KeyBadge"
    keyBadge.Size         = UDim2.new(0, 36, 0, 36)
    keyBadge.Position     = UDim2.new(0, 54, 0.5, -18)
    keyBadge.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
    keyBadge.TextColor3   = Color3.fromRGB(10, 10, 20)
    keyBadge.Font         = Enum.Font.GothamBold
    keyBadge.Text         = "E"
    keyBadge.TextScaled   = true
    keyBadge.Parent       = frame

    Instance.new("UICorner", keyBadge).CornerRadius = UDim.new(0, 6)

    -- Label text
    local label           = Instance.new("TextLabel")
    label.Name            = "Label"
    label.Size            = UDim2.new(1, -110, 1, 0)
    label.Position        = UDim2.new(0, 100, 0, 0)
    label.BackgroundTransparency = 1
    label.Text            = "Interact"
    label.TextColor3      = Color3.fromRGB(240, 240, 240)
    label.Font            = Enum.Font.GothamBold
    label.TextScaled      = true
    label.TextXAlignment  = Enum.TextXAlignment.Left
    label.Parent          = frame

    _promptGui   = sg
    _promptFrame = frame
    _promptLabel = label
    _promptIcon  = icon

    return sg
end

-- ─── Show / Hide Prompt ───────────────────────────────────────────────────────
local function showPrompt(label: string, icon: string)
    if not _promptFrame then return end
    if _promptGui then _promptGui.Enabled = true end
    _promptLabel.Text = label
    _promptIcon.Text  = icon or "🏏"
    _promptFrame.Visible = true
    _promptFrame.Size    = UDim2.new(0, 340, 0, 60)
    TweenService:Create(_promptFrame, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 380, 0, 66)
    }):Play()
end

local function hidePrompt()
    if not _promptFrame then return end
    local tween = TweenService:Create(_promptFrame, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Size = UDim2.new(0, 320, 0, 54)
    })
    tween:Play()
    tween.Completed:Connect(function()
        if _promptFrame then
            _promptFrame.Visible = false
        end
    end)
end

local function triggerInteract()
    if not _activeTag then return end

    if _activeTag == "ShopEntrance" then
        SignalBus:Fire(Enums.Signal.OpenShopUI)
        SignalBus:Fire("OpenShopUI")
        pcall(function()
            local uiFolder = LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
            local ShopUI = require(uiFolder:WaitForChild("ShopUI"))
            ShopUI.open()
        end)
    elseif _activeTag == "LuckySpinArea" then
        SignalBus:Fire(Enums.Signal.OpenLuckySpinUI)
        SignalBus:Fire("OpenLuckySpinUI")
        pcall(function()
            local uiFolder = LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
            local SpinWheelUI = require(uiFolder:WaitForChild("SpinWheelUI"))
            SpinWheelUI.open()
        end)
    else
        interactRE:FireServer(_activeTag)
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function InteractionController.init()
    buildPromptGui()

    if _promptFrame then
        _promptFrame.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                triggerInteract()
            end
        end)
    end

    -- Listen for server proximity events
    areaRE.OnClientEvent:Connect(function(data: { [string]: any })
        if data.Entered then
            _activeTag = data.Tag
            showPrompt(data.Label, data.Icon)
        else
            if _activeTag == data.Tag then
                _activeTag = nil
                hidePrompt()
            end
        end
    end)

    -- Forward interact input to server / client UI
    SignalBus:Connect("Input_Interact", function()
        triggerInteract()
    end)

    print("[InteractionController] Initialised.")
end

return InteractionController
