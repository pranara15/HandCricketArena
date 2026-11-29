--[[
    DailyRewardUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Daily login reward 7-day calendar popup UI with live timer
             and celebratory claim feedback.

    RESPONSIBILITIES:
      • Displays 7-day reward streak grid
      • Interactive Claim button for today's active reward
      • Visual checkmarks on claimed days
      • Countdown timer to next day's reset
      • Emits ClaimDailyReward RemoteEvent to server

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > DailyRewardUI
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local TweenUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local DailyRewardUI = {}
local _initialized = false
local _screenGui: ScreenGui? = nil
local _cardFrame: Frame?     = nil

-- ─── UI Factory Helpers ───────────────────────────────────────────────────────
local GOLD  = Color3.fromRGB(255, 215, 0)
local DARK  = Color3.fromRGB(10, 14, 30)
local NAVY  = Color3.fromRGB(16, 24, 52)
local WHITE = Color3.fromRGB(240, 240, 240)
local GREY  = Color3.fromRGB(160, 165, 185)
local GREEN = Color3.fromRGB(40, 180, 80)

local function frame(parent, name, size, pos, color, alpha)
    local f = Instance.new("Frame")
    f.Name = name; f.Size = size; f.Position = pos or UDim2.new()
    f.BackgroundColor3 = color or DARK; f.BackgroundTransparency = alpha or 0
    f.BorderSizePixel = 0; f.Parent = parent; return f
end

local function label(parent, name, text, size, pos, color, fontSize, xAlign)
    local l = Instance.new("TextLabel")
    l.Name = name; l.Size = size; l.Position = pos or UDim2.new()
    l.Text = text; l.TextColor3 = color or WHITE
    l.TextSize = fontSize or 14; l.Font = Enum.Font.GothamBold
    l.BackgroundTransparency = 1; l.TextXAlignment = xAlign or Enum.TextXAlignment.Center
    l.Parent = parent; return l
end

local function corner(parent, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = parent; return c
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke"); s.Color = color or GOLD; s.Thickness = thickness or 1.5; s.Parent = parent; return s
end

-- ─── Build Screen ─────────────────────────────────────────────────────────────
local function buildScreen()
    if _screenGui then return end

    _screenGui = Instance.new("ScreenGui")
    _screenGui.Name = "DailyRewardGui"
    _screenGui.ResetOnSpawn = false
    _screenGui.DisplayOrder = 50
    _screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    _screenGui.Enabled = false
    _screenGui.Parent = PlayerGui

    -- Backdrop (Dim overlay - clicking outside closes)
    local backdrop = Instance.new("TextButton")
    backdrop.Name = "Backdrop"
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
    backdrop.BackgroundTransparency = 0.55
    backdrop.Text = ""
    backdrop.AutoButtonColor = false
    backdrop.BorderSizePixel = 0
    backdrop.ZIndex = 1
    backdrop.Parent = _screenGui
    backdrop.Activated:Connect(function()
        DailyRewardUI.close()
    end)

    -- Card Container (ZIndex = 2, Active = true absorbs clicks)
    local card = frame(_screenGui, "DailyCard", UDim2.new(0, 520, 0, 310), UDim2.new(0.5, -260, 0.5, -155), DARK, 0.05)
    card.Active = true
    card.ZIndex = 2
    corner(card, 16)
    stroke(card, GOLD, 2)
    _cardFrame = card

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -38, 0, 10)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = GOLD
    closeBtn.TextSize = 18
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(30, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = card
    corner(closeBtn, 15)
    closeBtn.Activated:Connect(function() DailyRewardUI.close() end)
end

-- ─── Render 7-Day Calendar ───────────────────────────────────────────────────
local function renderCalendar(statusData: table)
    if not _cardFrame then return end
    _cardFrame:ClearAllChildren()

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -38, 0, 10)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = GOLD
    closeBtn.TextSize = 18
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(30, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = _cardFrame
    corner(closeBtn, 15)
    closeBtn.Activated:Connect(function() DailyRewardUI.close() end)

    label(_cardFrame, "Title", "🎁  DAILY LOGIN REWARDS", UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 10), GOLD, 18)
    label(_cardFrame, "Sub", "Log in every day to claim exclusive rewards & maintain your streak!", UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, 34), GREY, 11)

    local schedule = statusData.Schedule or (GameConfig.PROGRESSION and GameConfig.PROGRESSION.DAILY_REWARDS) or {}
    local streak   = statusData.Streak or 1
    local claimed  = statusData.ClaimedToday == true

    local grid = frame(_cardFrame, "Grid", UDim2.new(1, -24, 0, 190), UDim2.new(0, 12, 0, 54), Color3.new(0,0,0), 1)

    for i, r in ipairs(schedule) do
        local isToday   = (i == streak) and not claimed
        local isClaimed = (i < streak) or (i == streak and claimed)

        local cardBg = isToday and NAVY or (isClaimed and Color3.fromRGB(15, 22, 38) or Color3.fromRGB(20, 26, 50))
        local strokeCol = isToday and GOLD or (isClaimed and GREEN or GREY)

        local posX, posY, cardW
        if i <= 4 then
            posX = (i - 1) * 124
            posY = 0
            cardW = 118
        else
            posX = (i - 5) * 166
            posY = 96
            cardW = 160
        end

        local itemCard = frame(grid, "Day_" .. i, UDim2.new(0, cardW, 0, 88), UDim2.new(0, posX, 0, posY), cardBg, 0)
        corner(itemCard, 8)
        stroke(itemCard, strokeCol, isToday and 2 or 1)

        label(itemCard, "DayTitle", "DAY " .. i, UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, 4), isToday and GOLD or WHITE, 11)
        label(itemCard, "Icon", r.Icon or "🎁", UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 0, 20), WHITE, 22)
        label(itemCard, "Name", r.Name or "Reward", UDim2.new(1, -6, 0, 16), UDim2.new(0, 3, 0, 48), isClaimed and GREEN or WHITE, 11)

        if isClaimed then
            label(itemCard, "ClaimedTag", "✓ CLAIMED", UDim2.new(1, 0, 0, 14), UDim2.new(0, 0, 1, -18), GREEN, 10)
        elseif isToday then
            label(itemCard, "TodayTag", "★ TODAY", UDim2.new(1, 0, 0, 14), UDim2.new(0, 0, 1, -18), GOLD, 10)
        end
    end

    -- Bottom Claim Button
    local claimBtn = Instance.new("TextButton")
    claimBtn.Name = "ClaimBtn"
    claimBtn.Size = UDim2.new(0, 220, 0, 36)
    claimBtn.Position = UDim2.new(0.5, -110, 1, -44)
    claimBtn.Font = Enum.Font.GothamBold
    claimBtn.TextSize = 13
    claimBtn.BorderSizePixel = 0
    claimBtn.Parent = _cardFrame
    corner(claimBtn, 10)

    if claimed then
        claimBtn.Text = "CLAIMED TODAY ✓"
        claimBtn.TextColor3 = WHITE
        claimBtn.BackgroundColor3 = Color3.fromRGB(40, 50, 70)
    else
        claimBtn.Text = "CLAIM TODAY'S REWARD 🎁"
        claimBtn.TextColor3 = DARK
        claimBtn.BackgroundColor3 = GOLD

        claimBtn.Activated:Connect(function()
            local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
            Net.fireServer(Enums.RemoteEvent.ClaimDailyReward)

            -- Animate button feedback
            claimBtn.Text = "CLAIMED! 🎉"
            claimBtn.BackgroundColor3 = GREEN
            claimBtn.TextColor3 = WHITE

            task.delay(1.2, DailyRewardUI.close)
        end)
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────

local _cachedStatus: table? = nil
local _introDone = false

function DailyRewardUI.init()
    if _initialized then return end
    _initialized = true
    buildScreen()

    SignalBus:Connect(Enums.Signal.OpenDailyRewardUI, function(statusData: table?)
        _cachedStatus = statusData
        if _introDone then
            DailyRewardUI.open(statusData)
        end
    end)
    SignalBus:Connect("OpenDailyRewardUI", function(statusData: table?)
        _cachedStatus = statusData
        if _introDone then
            DailyRewardUI.open(statusData)
        end
    end)

    -- Wait until camera intro movements conclude before popping up
    SignalBus:Once(Enums.Signal.CameraIntroComplete, function()
        _introDone = true
        task.wait(0.5) -- slight delay after camera settles on player
        DailyRewardUI.open(_cachedStatus)
    end)

    print("[DailyRewardUI] Initialized (triggers on CameraIntroComplete).")
end

function DailyRewardUI.open(statusData: table?)
    buildScreen()
    if not _screenGui or not _cardFrame then return end
    renderCalendar(statusData or {})
    _screenGui.Enabled = true

    local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
    if backdrop then
        backdrop.BackgroundTransparency = 1
        TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 0.55 }, 0.25)
    end

    _cardFrame.Size = UDim2.new(0, 480, 0, 280)
    _cardFrame.Position = UDim2.new(0.5, -240, 0.5, -140)
    _cardFrame.BackgroundTransparency = 0.05
    TweenUtil.play(_cardFrame, "Spring", {
        Size = UDim2.new(0, 520, 0, 310),
        Position = UDim2.new(0.5, -260, 0.5, -155),
    }, 0.35)
end

function DailyRewardUI.close()
    if _screenGui and _cardFrame then
        local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
        if backdrop then
            TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 1 }, 0.2)
        end
        TweenUtil.play(_cardFrame, "Smooth", {
            Size = UDim2.new(0, 480, 0, 280),
            Position = UDim2.new(0.5, -240, 0.5, -140),
            BackgroundTransparency = 0.8,
        }, 0.2)
        task.delay(0.2, function()
            if _screenGui then _screenGui.Enabled = false end
        end)
    end
end

return DailyRewardUI
