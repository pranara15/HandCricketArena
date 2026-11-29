--[[
    SpinWheelUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Lucky Spin Wheel client UI & animation controller.

    RESPONSIBILITIES:
      • Displays 2D circular spin wheel with 8 configurable reward slots
      • Free spin countdown timer & spin token indicators
      • Smooth easing spin animation landing on server-selected slot
      • Reward reveal celebration modal with duplicate conversion badge
      • Anti-spam button debouncing

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > SpinWheelUI
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local TweenUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))

local SpinWheelUI = {}
local _initialized = false

local _screenGui: ScreenGui?     = nil
local _mainPanel: Frame?         = nil
local _wheelContainer: Frame?    = nil
local _spinButton: TextButton?   = nil
local _timerLabel: TextLabel?    = nil
local _statusData: table         = { CanFreeSpin = true, RemainingSeconds = 0, NextFreeSpinTimestamp = 0, SpinTokens = 0 }
local _isSpinning: boolean       = false
local _currentAngle: number      = 0
local _timerConn: RBXScriptConnection? = nil  -- Phase 8: stored so it can be cleaned up on hide

local THEME = {
    BG       = Color3.fromRGB(12, 12, 24),
    Panel    = Color3.fromRGB(20, 20, 40),
    Gold     = Color3.fromRGB(255, 215, 0),
    GoldDark = Color3.fromRGB(180, 140, 0),
    White    = Color3.fromRGB(240, 240, 255),
    Grey     = Color3.fromRGB(150, 155, 180),
    Border   = Color3.fromRGB(50, 55, 95),
    Green    = Color3.fromRGB(40, 180, 80),
}

local function frame(parent, name, size, pos, color, alpha)
    local f = Instance.new("Frame")
    f.Name = name; f.Size = size; f.Position = pos or UDim2.new()
    f.BackgroundColor3 = color or THEME.Panel; f.BackgroundTransparency = alpha or 0
    f.BorderSizePixel = 0; f.Parent = parent; return f
end

local function label(parent, name, text, size, pos, color, fontSize, xAlign)
    local l = Instance.new("TextLabel")
    l.Name = name; l.Size = size; l.Position = pos or UDim2.new()
    l.Text = text; l.TextColor3 = color or THEME.White
    l.TextSize = fontSize or 14; l.Font = Enum.Font.BuilderSansBold
    l.RichText = true
    l.BackgroundTransparency = 1; l.TextXAlignment = xAlign or Enum.TextXAlignment.Center
    l.Parent = parent; return l
end

local function corner(parent, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = parent; return c
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke"); s.Color = color or THEME.Gold; s.Thickness = thickness or 1.5; s.Parent = parent; return s
end

-- ─── Build Screen ─────────────────────────────────────────────────────────────
local function buildScreen()
    if _screenGui then return end

    local sg = Instance.new("ScreenGui")
    sg.Name           = "LuckySpinGui"
    sg.ResetOnSpawn   = false
    sg.DisplayOrder   = 50
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Enabled        = false
    sg.IgnoreGuiInset = true
    sg.Parent         = PlayerGui
    _screenGui        = sg

    -- Dim Backdrop (Clicking outside closes wheel)
    local backdrop = Instance.new("TextButton")
    backdrop.Name = "Backdrop"
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
    backdrop.BackgroundTransparency = 0.55
    backdrop.Text = ""
    backdrop.AutoButtonColor = false
    backdrop.BorderSizePixel = 0
    backdrop.ZIndex = 1
    backdrop.Parent = sg
    backdrop.Activated:Connect(function()
        if not _isSpinning then SpinWheelUI.close() end
    end)

    -- Main Container (Compact 480x490 to fit all screen sizes perfectly)
    local main = frame(sg, "MainPanel", UDim2.new(0, 480, 0, 490), UDim2.new(0.5, -240, 0.5, -245), THEME.Panel, 0)
    main.Active = true
    main.ZIndex = 2
    corner(main, 18)
    stroke(main, THEME.Gold, 2.5)
    _mainPanel = main

    -- Header
    label(main, "Title", "🎰  LUCKY SPIN WHEEL", UDim2.new(1, 0, 0, 32), UDim2.new(0, 0, 0, 10), THEME.Gold, 20)
    label(main, "Sub", "Spin daily for free Coins, XP, Emotes & Exclusive Gear!", UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, 40), THEME.Grey, 11)

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 32, 0, 32)
    closeBtn.Position = UDim2.new(1, -42, 0, 10)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = THEME.Gold
    closeBtn.TextSize = 18
    closeBtn.Font = Enum.Font.BuilderSansBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.ZIndex = 3
    closeBtn.Parent = main
    corner(closeBtn, 10)
    closeBtn.Activated:Connect(function()
        if not _isSpinning then SpinWheelUI.close() end
    end)

    -- Wheel Outer Frame (270x270)
    local wheelFrame = frame(main, "WheelContainer", UDim2.new(0, 270, 0, 270), UDim2.new(0.5, -135, 0, 68), Color3.fromRGB(15, 15, 30), 0)
    wheelFrame.ZIndex = 2
    corner(wheelFrame, 135)
    stroke(wheelFrame, THEME.Gold, 3.5)
    _wheelContainer = wheelFrame

    -- Build 8 Wheel Slots (rotated slices inside wheelContainer)
    local slots = (GameConfig.LUCKY_SPIN and GameConfig.LUCKY_SPIN.SLOTS) or {}
    local numSlots = #slots > 0 and #slots or 8
    local anglePerSlot = 360 / numSlots

    for i, slot in ipairs(slots) do
        local slotHolder = frame(wheelFrame, "SlotHolder_" .. i, UDim2.new(1, 0, 1, 0), UDim2.new(), Color3.new(0,0,0), 1)
        slotHolder.Rotation = (i - 1) * anglePerSlot

        -- Item badge positioned outward
        local badge = frame(slotHolder, "Badge", UDim2.new(0, 74, 0, 52), UDim2.new(0.5, -37, 0, 10), slot.Color or Color3.fromRGB(40, 50, 80), 0.15)
        corner(badge, 8)
        stroke(badge, slot.Color or THEME.Gold, 1.5)

        label(badge, "Icon", slot.Icon or "🎁", UDim2.new(1, 0, 0, 22), UDim2.new(0, 0, 0, 4), THEME.White, 18)
        local nameLabel = label(badge, "Name", slot.Name or "Reward", UDim2.new(1, -4, 0, 22), UDim2.new(0, 2, 0, 26), THEME.White, 9.5)
        nameLabel.TextWrapped = true
    end

    -- Centre Hub Cap
    local hub = frame(main, "WheelHub", UDim2.new(0, 52, 0, 52), UDim2.new(0.5, -26, 0, 177), THEME.Gold, 0)
    hub.ZIndex = 3
    corner(hub, 26)
    stroke(hub, THEME.White, 2)
    label(hub, "HubIcon", "⭐", UDim2.new(1, 0, 1, 0), UDim2.new(), THEME.Panel, 22)

    -- Pointer Arrow (Top of wheel pointing DOWN)
    local pointer = frame(main, "Pointer", UDim2.new(0, 28, 0, 34), UDim2.new(0.5, -14, 0, 54), Color3.fromRGB(255, 60, 60), 0)
    pointer.ZIndex = 4
    corner(pointer, 6)
    stroke(pointer, THEME.White, 2)
    label(pointer, "Arrow", "▼", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 2), THEME.White, 20)

    -- Status & Timer Area
    _timerLabel = label(main, "TimerLabel", "Free Spin Available!", UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 0, 350), THEME.Gold, 13)

    -- Spin Action Button
    local spinBtn = Instance.new("TextButton")
    spinBtn.Name = "SpinButton"
    spinBtn.Size = UDim2.new(0, 240, 0, 44)
    spinBtn.Position = UDim2.new(0.5, -120, 0, 378)
    spinBtn.Text = "SPIN NOW! 🎰"
    spinBtn.TextColor3 = THEME.BG
    spinBtn.TextSize = 16
    spinBtn.Font = Enum.Font.BuilderSansExtraBold
    spinBtn.RichText = true
    spinBtn.BackgroundColor3 = THEME.Gold
    spinBtn.BorderSizePixel = 0
    spinBtn.Active = true
    spinBtn.ZIndex = 3
    spinBtn.Parent = main
    corner(spinBtn, 12)
    stroke(spinBtn, THEME.White, 1.5)
    _spinButton = spinBtn

    spinBtn.Activated:Connect(function()
        SpinWheelUI.requestSpin()
    end)

    -- Bottom tip
    label(main, "Tip", "Duplicate cosmetics won on the wheel automatically convert to Coins!", UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 1, -22), THEME.Grey, 10)
end

-- ─── Format Time Helper ───────────────────────────────────────────────────────
local function formatTime(seconds: number): string
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    return string.format("%02d:%02d:%02d", h, m, s)
end

-- ─── Update UI State ─────────────────────────────────────────────────────────
local function updateStatusUI()
    if not _spinButton or not _timerLabel then return end

    local now = os.time()
    local nextSpin = _statusData.NextFreeSpinTimestamp or 0
    local remaining = math.max(0, nextSpin - now)
    local canFreeSpin = (remaining == 0) or (_statusData.CanFreeSpin == true)
    local tokens = _statusData.SpinTokens or 0

    if _isSpinning then
        _spinButton.Text = "SPINNING... 🎲"
        _spinButton.BackgroundColor3 = Color3.fromRGB(100, 100, 130)
        _timerLabel.Text = "Good luck!"
        _timerLabel.TextColor3 = THEME.Gold
        return
    end

    if canFreeSpin then
        _spinButton.Text = "FREE SPIN! 🎰"
        _spinButton.TextColor3 = THEME.BG
        _spinButton.BackgroundColor3 = THEME.Gold
        _timerLabel.Text = "✨ Free Spin Available Now!"
        _timerLabel.TextColor3 = THEME.Green
    elseif tokens > 0 then
        _spinButton.Text = ("USE TOKEN (%d) 🎟️"):format(tokens)
        _spinButton.TextColor3 = THEME.White
        _spinButton.BackgroundColor3 = THEME.Green
        _timerLabel.Text = ("Next Free Spin in: %s"):format(formatTime(remaining))
        _timerLabel.TextColor3 = THEME.Grey
    else
        _spinButton.Text = "ON COOLDOWN ⏳"
        _spinButton.TextColor3 = THEME.Grey
        _spinButton.BackgroundColor3 = Color3.fromRGB(45, 50, 75)
        _timerLabel.Text = ("Next Free Spin in: %s"):format(formatTime(remaining))
        _timerLabel.TextColor3 = THEME.Grey
    end
end

-- ─── Live Timer Heartbeat ─────────────────────────────────────────────────────
-- Phase 8: connection is stored and disconnected when the GUI closes to prevent
-- a persistent per-frame callback running when the wheel is not open.
local function startTimerLoop()
    if _timerConn then return end  -- already running
    _timerConn = RunService.Heartbeat:Connect(function()
        if _screenGui and _screenGui.Enabled and not _isSpinning then
            updateStatusUI()
        end
    end)
end

local function stopTimerLoop()
    if _timerConn then
        _timerConn:Disconnect()
        _timerConn = nil
    end
end

-- ─── Celebration Reward Modal ─────────────────────────────────────────────────
local function showRewardCelebration(reward: table, convertedToCoins: boolean, convertedAmount: number)
    local sg = _screenGui
    if not sg then return end

    local modal = frame(sg, "CelebrationModal", UDim2.new(0, 380, 0, 290), UDim2.new(0.5, -190, 0.5, -145), THEME.Panel, 0)
    corner(modal, 18)
    stroke(modal, THEME.Gold, 3)

    label(modal, "Congrats", "🎉 YOU WON! 🎉", UDim2.new(1, 0, 0, 34), UDim2.new(0, 0, 0, 14), THEME.Gold, 20)
    label(modal, "Icon", reward.Icon or "🎁", UDim2.new(1, 0, 0, 52), UDim2.new(0, 0, 0, 52), THEME.White, 46)
    label(modal, "Name", reward.Name or "Reward", UDim2.new(1, -20, 0, 24), UDim2.new(0, 10, 0, 110), THEME.White, 17)

    if convertedToCoins then
        label(modal, "ConvertBadge", ("(Already Owned! Converted to +%d Coins 🪙)"):format(convertedAmount or 250),
            UDim2.new(1, -20, 0, 22), UDim2.new(0, 10, 0, 140), Color3.fromRGB(255, 200, 60), 12)
    else
        label(modal, "Rarity", (reward.Rarity or "Exclusive") .. " Reward Added to Inventory!",
            UDim2.new(1, -20, 0, 22), UDim2.new(0, 10, 0, 140), THEME.Green, 12)
    end

    local claimBtn = Instance.new("TextButton")
    claimBtn.Name = "ClaimRewardBtn"
    claimBtn.Size = UDim2.new(0, 190, 0, 44)
    claimBtn.Position = UDim2.new(0.5, -95, 1, -58)
    claimBtn.Text = "AWESOME! ✨"
    claimBtn.TextColor3 = THEME.BG
    claimBtn.TextSize = 16
    claimBtn.Font = Enum.Font.BuilderSansExtraBold
    claimBtn.RichText = true
    claimBtn.BackgroundColor3 = THEME.Gold
    claimBtn.BorderSizePixel = 0
    claimBtn.Parent = modal
    corner(claimBtn, 12)

    claimBtn.Activated:Connect(function()
        TweenService:Create(modal, TweenInfo.new(0.2), { Size = UDim2.new(0, 0, 0, 0) }):Play()
        task.delay(0.2, function() modal:Destroy() end)
    end)

    -- Pop in animation
    modal.Size = UDim2.new(0, 100, 0, 80)
    modal.Position = UDim2.new(0.5, -50, 0.5, -40)
    TweenService:Create(modal, TweenInfo.new(0.35, Enum.EasingStyle.Back), {
        Size     = UDim2.new(0, 380, 0, 290),
        Position = UDim2.new(0.5, -190, 0.5, -145),
    }):Play()
end

-- ─── Spin Animation & Server Trigger ──────────────────────────────────────────
function SpinWheelUI.requestSpin()
    if _isSpinning then return end

    local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local ok, result = Net.invokeServer(Enums.RemoteFunction.SpinWheel)

    if not ok or not result or type(result) ~= "table" or not result.Success then
        local errMsg = (type(result) == "table" and result.Error) or "Could not spin. Please try again."
        warn("[SpinWheelUI] Spin failed:", errMsg)
        if _timerLabel then
            _timerLabel.Text = "⚠️ " .. tostring(errMsg)
            _timerLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
        end
        return
    end

    -- Valid spin outcome received
    _isSpinning = true
    updateStatusUI()

    local winningSlotIndex = result.SlotIndex or 1
    local slots = (GameConfig.LUCKY_SPIN and GameConfig.LUCKY_SPIN.SLOTS) or {}
    local numSlots = #slots > 0 and #slots or 8
    local anglePerSlot = 360 / numSlots

    -- Calculate target rotation:
    -- Pointer is at TOP (0 deg). Slot index i starts at (i-1)*anglePerSlot.
    -- To bring slot i to TOP (0 deg), the wheel must rotate so that (i-1)*anglePerSlot aligns with 0.
    -- Angle needed = 360 - ((winningSlotIndex - 1) * anglePerSlot)
    local targetAngleOnWheel = (360 - ((winningSlotIndex - 1) * anglePerSlot)) % 360
    local fullRotations = 5 * 360  -- 5 full fast spins
    local finalRotation = fullRotations + targetAngleOnWheel

    -- Animate wheel rotation smoothly using NumberSequence / Tween
    local spinTime = 4.2
    local spinVal = Instance.new("NumberValue")
    spinVal.Value = 0

    spinVal.Changed:Connect(function(val)
        if _wheelContainer then
            _wheelContainer.Rotation = val % 360
        end
    end)

    local tween = TweenService:Create(
        spinVal,
        TweenInfo.new(spinTime, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
        { Value = finalRotation }
    )
    tween:Play()

    tween.Completed:Connect(function()
        spinVal:Destroy()
        _isSpinning = false
        _statusData.NextFreeSpinTimestamp = result.NextFreeSpinTimestamp or (os.time() + 86400)
        _statusData.CanFreeSpin = false

        updateStatusUI()

        -- Show celebratory reward popup
        showRewardCelebration(result.Reward, result.ConvertedToCoins, result.ConvertedCoinsAmount)

        -- Fire client signal for other UI systems
        SignalBus:Fire(Enums.Signal.SpinWheelCompleted, result)
    end)
end

-- ─── Fetch Status & Refresh ───────────────────────────────────────────────────
function SpinWheelUI.fetchStatus()
    local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local ok, status = Net.invokeServer(Enums.RemoteFunction.GetSpinStatus)
    if ok and status and type(status) == "table" then
        _statusData = status
        updateStatusUI()
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function SpinWheelUI.init()
    if _initialized then return end
    _initialized = true
    buildScreen()

    SignalBus:Connect(Enums.Signal.OpenLuckySpinUI, function()
        SpinWheelUI.open()
    end)
    SignalBus:Connect("OpenLuckySpinUI", function()
        SpinWheelUI.open()
    end)

    print("[SpinWheelUI] Initialized.")
end

function SpinWheelUI.open()
    buildScreen()
    if not _screenGui or not _mainPanel then return end
    _screenGui.Enabled = true

    local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
    if backdrop then
        backdrop.BackgroundTransparency = 1
        TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 0.55 }, 0.25)
    end

    _mainPanel.Size = UDim2.new(0, 420, 0, 430)
    _mainPanel.Position = UDim2.new(0.5, -210, 0.5, -215)
    _mainPanel.BackgroundTransparency = 0
    TweenUtil.play(_mainPanel, "Spring", {
        Size = UDim2.new(0, 480, 0, 490),
        Position = UDim2.new(0.5, -240, 0.5, -245),
    }, 0.35)

    startTimerLoop()
    task.spawn(SpinWheelUI.fetchStatus)
end

function SpinWheelUI.close()
    if _screenGui and _mainPanel and not _isSpinning then
        local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
        if backdrop then
            TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 1 }, 0.2)
        end
        TweenUtil.play(_mainPanel, "Smooth", {
            Size = UDim2.new(0, 420, 0, 430),
            Position = UDim2.new(0.5, -210, 0.5, -215),
            BackgroundTransparency = 0.8,
        }, 0.2)
        task.delay(0.2, function()
            if _screenGui and not _isSpinning then
                _screenGui.Enabled = false
                stopTimerLoop()
            end
        end)
    end
end

return SpinWheelUI
