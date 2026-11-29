local target = game.StarterPlayer.StarterPlayerScripts.UI.SpinWheelUI
if not target then
    local parent = game.StarterPlayer.StarterPlayerScripts.UI
    target = Instance.new("ModuleScript")
    target.Name = "SpinWheelUI"
    target.Parent = parent
end
target.Source = [====[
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
    l.TextSize = fontSize or 14; l.Font = Enum.Font.GothamBold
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
    sg.DisplayOrder   = 25
    sg.Enabled        = false
    sg.IgnoreGuiInset = true
    sg.Parent         = PlayerGui
    _screenGui        = sg

    -- Dim Backdrop
    local backdrop = frame(sg, "Backdrop", UDim2.new(1, 0, 1, 0), UDim2.new(), Color3.new(0,0,0), 0.55)
    local backBtn = Instance.new("TextButton")
    backBtn.Size = UDim2.new(1, 0, 1, 0)
    backBtn.BackgroundTransparency = 1
    backBtn.Text = ""
    backBtn.Parent = backdrop
    backBtn.Activated:Connect(function()
        if not _isSpinning then SpinWheelUI.close() end
    end)

    -- Main Container
    local main = frame(sg, "MainPanel", UDim2.new(0, 620, 0, 640), UDim2.new(0.5, -310, 0.5, -320), THEME.Panel, 0)
    corner(main, 20)
    stroke(main, THEME.Gold, 2.5)
    _mainPanel = main

    -- Header
    label(main, "Title", "🎰  LUCKY SPIN WHEEL", UDim2.new(1, 0, 0, 44), UDim2.new(0, 0, 0, 12), THEME.Gold, 22)
    label(main, "Sub", "Spin daily for free Coins, XP, Emotes & Exclusive Gear!", UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 0, 52), THEME.Grey, 13)

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 38, 0, 38)
    closeBtn.Position = UDim2.new(1, -48, 0, 14)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = THEME.Gold
    closeBtn.TextSize = 20
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = main
    corner(closeBtn, 12)
    closeBtn.Activated:Connect(function()
        if not _isSpinning then SpinWheelUI.close() end
    end)

    -- Wheel Outer Frame
    local wheelFrame = frame(main, "WheelContainer", UDim2.new(0, 360, 0, 360), UDim2.new(0.5, -180, 0, 84), Color3.fromRGB(15, 15, 30), 0)
    corner(wheelFrame, 180)
    stroke(wheelFrame, THEME.Gold, 4)
    _wheelContainer = wheelFrame

    -- Build 8 Wheel Slots (rotated slices inside wheelContainer)
    local slots = (GameConfig.LUCKY_SPIN and GameConfig.LUCKY_SPIN.SLOTS) or {}
    local numSlots = #slots > 0 and #slots or 8
    local anglePerSlot = 360 / numSlots

    for i, slot in ipairs(slots) do
        local slotHolder = frame(wheelFrame, "SlotHolder_" .. i, UDim2.new(1, 0, 1, 0), UDim2.new(), Color3.new(0,0,0), 1)
        slotHolder.Rotation = (i - 1) * anglePerSlot

        -- Item badge positioned outward
        local badge = frame(slotHolder, "Badge", UDim2.new(0, 100, 0, 70), UDim2.new(0.5, -50, 0, 18), slot.Color or Color3.fromRGB(40, 50, 80), 0.15)
        corner(badge, 8)
        stroke(badge, slot.Color or THEME.Gold, 1.5)

        label(badge, "Icon", slot.Icon or "🎁", UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 6), THEME.White, 24)
        local nameLabel = label(badge, "Name", slot.Name or "Reward", UDim2.new(1, -4, 0, 24), UDim2.new(0, 2, 0, 38), THEME.White, 11)
        nameLabel.TextWrapped = true
    end

    -- Centre Hub Cap
    local hub = frame(main, "WheelHub", UDim2.new(0, 70, 0, 70), UDim2.new(0.5, -35, 0, 229), THEME.Gold, 0)
    corner(hub, 35)
    stroke(hub, THEME.White, 2)
    label(hub, "HubIcon", "⭐", UDim2.new(1, 0, 1, 0), UDim2.new(), THEME.Panel, 28)

    -- Pointer Arrow (Top of wheel pointing DOWN)
    local pointer = frame(main, "Pointer", UDim2.new(0, 36, 0, 44), UDim2.new(0.5, -18, 0, 68), Color3.fromRGB(255, 60, 60), 0)
    corner(pointer, 6)
    stroke(pointer, THEME.White, 2)
    label(pointer, "Arrow", "▼", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 2), THEME.White, 24)

    -- Status & Timer Area
    _timerLabel = label(main, "TimerLabel", "Free Spin Available!", UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 460), THEME.Gold, 14)

    -- Spin Action Button
    local spinBtn = Instance.new("TextButton")
    spinBtn.Name = "SpinButton"
    spinBtn.Size = UDim2.new(0, 280, 0, 52)
    spinBtn.Position = UDim2.new(0.5, -140, 0, 495)
    spinBtn.Text = "SPIN NOW! 🎰"
    spinBtn.TextColor3 = THEME.BG
    spinBtn.TextSize = 18
    spinBtn.Font = Enum.Font.GothamBold
    spinBtn.BackgroundColor3 = THEME.Gold
    spinBtn.BorderSizePixel = 0
    spinBtn.Parent = main
    corner(spinBtn, 14)
    stroke(spinBtn, THEME.White, 1.5)
    _spinButton = spinBtn

    spinBtn.Activated:Connect(function()
        SpinWheelUI.requestSpin()
    end)

    -- Bottom tip
    label(main, "Tip", "Duplicate cosmetics won on the wheel automatically convert to Coins!", UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 1, -36), THEME.Grey, 11)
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
RunService.Heartbeat:Connect(function()
    if _screenGui and _screenGui.Enabled and not _isSpinning then
        updateStatusUI()
    end
end)

-- ─── Celebration Reward Modal ─────────────────────────────────────────────────
local function showRewardCelebration(reward: table, convertedToCoins: boolean, convertedAmount: number)
    local sg = _screenGui
    if not sg then return end

    local modal = frame(sg, "CelebrationModal", UDim2.new(0, 420, 0, 320), UDim2.new(0.5, -210, 0.5, -160), THEME.Panel, 0)
    corner(modal, 18)
    stroke(modal, THEME.Gold, 3)

    label(modal, "Congrats", "🎉 YOU WON! 🎉", UDim2.new(1, 0, 0, 36), UDim2.new(0, 0, 0, 16), THEME.Gold, 22)
    label(modal, "Icon", reward.Icon or "🎁", UDim2.new(1, 0, 0, 60), UDim2.new(0, 0, 0, 60), THEME.White, 52)
    label(modal, "Name", reward.Name or "Reward", UDim2.new(1, -20, 0, 26), UDim2.new(0, 10, 0, 126), THEME.White, 18)

    if convertedToCoins then
        local sub = label(modal, "ConvertBadge", ("(Already Owned! Converted to +%d Coins 🪙)"):format(convertedAmount or 250),
            UDim2.new(1, -20, 0, 22), UDim2.new(0, 10, 0, 156), Color3.fromRGB(255, 200, 60), 12)
    else
        label(modal, "Rarity", (reward.Rarity or "Exclusive") .. " Reward Added to Inventory!",
            UDim2.new(1, -20, 0, 22), UDim2.new(0, 10, 0, 156), THEME.Green, 12)
    end

    local claimBtn = Instance.new("TextButton")
    claimBtn.Name = "ClaimRewardBtn"
    claimBtn.Size = UDim2.new(0, 200, 0, 46)
    claimBtn.Position = UDim2.new(0.5, -100, 1, -66)
    claimBtn.Text = "AWESOME! ✨"
    claimBtn.TextColor3 = THEME.BG
    claimBtn.TextSize = 16
    claimBtn.Font = Enum.Font.GothamBold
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
        Size     = UDim2.new(0, 420, 0, 320),
        Position = UDim2.new(0.5, -210, 0.5, -160),
    }):Play()
end

-- ─── Spin Animation & Server Trigger ──────────────────────────────────────────
function SpinWheelUI.requestSpin()
    if _isSpinning then return end

    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local ok, result = pcall(function()
        return Net.invokeServer(Enums.RemoteFunction.SpinWheel)
    end)

    if not ok or not result or not result.Success then
        local errMsg = (result and result.Error) or "Could not spin. Please try again."
        warn("[SpinWheelUI] Spin failed:", errMsg)
        if _timerLabel then
            _timerLabel.Text = "⚠️ " .. errMsg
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
    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local ok, status = pcall(function()
        return Net.invokeServer(Enums.RemoteFunction.GetSpinStatus)
    end)
    if ok and status then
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

    print("[SpinWheelUI] Initialized.")
end

function SpinWheelUI.open()
    buildScreen()
    if not _screenGui or not _mainPanel then return end
    SpinWheelUI.fetchStatus()
    _screenGui.Enabled = true
    TweenUtil.play(_mainPanel, "Spring", { Position = UDim2.new(0.5, -310, 0.5, -320) })
end

function SpinWheelUI.close()
    if _screenGui and not _isSpinning then
        _screenGui.Enabled = false
    end
end

return SpinWheelUI

]====]
return "Synced SpinWheelUI"
