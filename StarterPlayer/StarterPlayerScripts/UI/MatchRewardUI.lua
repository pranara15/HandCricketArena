--[[
    MatchRewardUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4: Redesigned, animated post-match reward screen.

    RESPONSIBILITIES:
      • Sequential pop-in animations for coins, XP, and level progress
      • Level-up banner celebration
      • Unlocked achievements & cosmetics cards
      • Play Again / Return to Lobby buttons

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > MatchRewardUI
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local TweenUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local MatchRewardUI = {}
local _initialized = false
local _screenGui: ScreenGui? = nil
local _cardFrame: Frame?     = nil

-- ─── UI Factory Helpers ───────────────────────────────────────────────────────
local GOLD  = Color3.fromRGB(255, 215, 0)
local DARK  = Color3.fromRGB(10, 14, 30)
local NAVY  = Color3.fromRGB(16, 24, 52)
local WHITE = Color3.fromRGB(240, 240, 240)
local GREY  = Color3.fromRGB(160, 165, 185)
local GREEN = Color3.fromRGB(52, 170, 85)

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
    l.TextSize = fontSize or 16; l.Font = Enum.Font.GothamBold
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
    _screenGui.Name = "MatchRewardGui"
    _screenGui.ResetOnSpawn = false
    _screenGui.DisplayOrder = 30
    _screenGui.Enabled = false
    _screenGui.Parent = PlayerGui

    -- Backdrop
    frame(_screenGui, "Backdrop", UDim2.new(1, 0, 1, 0), UDim2.new(), Color3.new(0,0,0), 0.6)

    -- Card Container
    local card = frame(_screenGui, "RewardCard", UDim2.new(0, 520, 0, 480), UDim2.new(0.5, -260, 0.5, -240), DARK, 0.05)
    corner(card, 16)
    stroke(card, GOLD, 2)
    _cardFrame = card
end

-- ─── Play Animated Presentation ───────────────────────────────────────────────
function MatchRewardUI.playPresentation(data: table)
    buildScreen()
    if not _screenGui or not _cardFrame then return end
    _cardFrame:ClearAllChildren()
    _screenGui.Enabled = true

    -- Pop in container
    _cardFrame.Position = UDim2.new(0.5, -260, 0.5, -240)
    TweenUtil.play(_cardFrame, "Spring", { Position = UDim2.new(0.5, -260, 0.5, -240) })

    -- 1. Header (Victory / Match Complete)
    local headerText = data.IsWinner and "🏆 VICTORY!" or (data.IsDraw and "🤝 MATCH DRAW!" or "🏏 MATCH COMPLETE")
    local headerColor = data.IsWinner and GOLD or (data.IsDraw and WHITE or GREY)
    local headerLbl = label(_cardFrame, "Header", headerText, UDim2.new(1, 0, 0, 44), UDim2.new(0, 0, 0, 16), headerColor, 26)

    -- 2. Rewards Box (Coins + XP)
    local rBox = frame(_cardFrame, "RewardsBox", UDim2.new(1, -40, 0, 100), UDim2.new(0, 20, 0, 70), NAVY, 0.3)
    corner(rBox, 12)

    local coinsLbl = label(rBox, "Coins", "+0 Coins 🪙", UDim2.new(0.5, 0, 1, 0), UDim2.new(0, 0, 0, 0), GOLD, 20)
    local xpLbl    = label(rBox, "XP",    "+0 XP ⭐",    UDim2.new(0.5, 0, 1, 0), UDim2.new(0.5, 0, 0, 0), Color3.fromRGB(170, 60, 255), 20)

    -- Animate Coin counter
    task.spawn(function()
        local targetCoins = data.CoinsEarned or 0
        for c = 0, targetCoins, math.max(1, math.floor(targetCoins / 20)) do
            coinsLbl.Text = "+" .. tostring(c) .. " Coins 🪙"
            task.wait(0.02)
        end
        coinsLbl.Text = "+" .. tostring(targetCoins) .. " Coins 🪙"
    end)

    -- Animate XP counter
    task.spawn(function()
        local targetXP = data.XPEarned or 0
        for x = 0, targetXP, math.max(1, math.floor(targetXP / 20)) do
            xpLbl.Text = "+" .. tostring(x) .. " XP ⭐"
            task.wait(0.02)
        end
        xpLbl.Text = "+" .. tostring(targetXP) .. " XP ⭐"
    end)

    -- 3. Level Progression Bar
    local lvlBox = frame(_cardFrame, "LevelBox", UDim2.new(1, -40, 0, 80), UDim2.new(0, 20, 0, 185), NAVY, 0.3)
    corner(lvlBox, 12)

    local curLvl = data.NewLevel or 1
    label(lvlBox, "LevelText", "LEVEL " .. tostring(curLvl), UDim2.new(1, -24, 0, 26), UDim2.new(0, 12, 0, 10), WHITE, 16, Enum.TextXAlignment.Left)

    local barBg = frame(lvlBox, "BarBg", UDim2.new(1, -24, 0, 14), UDim2.new(0, 12, 0, 46), Color3.fromRGB(20, 26, 50), 0)
    corner(barBg, 7)

    local curXP = data.NewXP or 0
    local reqXP = _G.LevelManager and _G.LevelManager.getXPForLevel(curLvl + 1) or (100 * curLvl)
    local pct   = math.clamp(curXP / math.max(1, reqXP), 0, 1)

    local barFill = frame(barBg, "BarFill", UDim2.new(0, 0, 1, 0), UDim2.new(), GOLD, 0)
    corner(barFill, 7)
    TweenUtil.play(barFill, "Smooth", { Size = UDim2.new(pct, 0, 1, 0) }, 1.0)

    -- Level Up Banner (if leveled up)
    if data.LeveledUp then
        task.delay(0.5, function()
            local banner = frame(_cardFrame, "LevelUpBanner", UDim2.new(1, -40, 0, 40), UDim2.new(0, 20, 0, 280), Color3.fromRGB(170, 60, 255), 0)
            corner(banner, 10)
            label(banner, "Text", "🎉 LEVEL UP! REACHED LEVEL " .. tostring(curLvl) .. "! 🎉", UDim2.new(1, 0, 1, 0), UDim2.new(), WHITE, 15)
            TweenUtil.play(banner, "Spring", { Size = UDim2.new(1, -40, 0, 40) })
        end)
    end

    -- 4. Action Buttons (Play Again & Return Lobby)
    local btnContainer = frame(_cardFrame, "Btns", UDim2.new(1, -40, 0, 50), UDim2.new(0, 20, 1, -66), Color3.new(0,0,0), 1)

    local playBtn = Instance.new("TextButton")
    playBtn.Name = "PlayAgainBtn"
    playBtn.Size = UDim2.new(0.48, 0, 1, 0)
    playBtn.Position = UDim2.new(0, 0, 0, 0)
    playBtn.Text = "PLAY AGAIN 🔄"
    playBtn.TextColor3 = DARK
    playBtn.Font = Enum.Font.GothamBold
    playBtn.TextSize = 15
    playBtn.BackgroundColor3 = GREEN
    playBtn.BorderSizePixel = 0
    playBtn.Parent = btnContainer
    corner(playBtn, 10)

    local lobbyBtn = Instance.new("TextButton")
    lobbyBtn.Name = "LobbyBtn"
    lobbyBtn.Size = UDim2.new(0.48, 0, 1, 0)
    lobbyBtn.Position = UDim2.new(0.52, 0, 0, 0)
    lobbyBtn.Text = "RETURN TO LOBBY 🏠"
    lobbyBtn.TextColor3 = WHITE
    lobbyBtn.Font = Enum.Font.GothamBold
    lobbyBtn.TextSize = 15
    lobbyBtn.BackgroundColor3 = Color3.fromRGB(40, 50, 80)
    lobbyBtn.BorderSizePixel = 0
    lobbyBtn.Parent = btnContainer
    corner(lobbyBtn, 10)

    local function dismissAndFire(eventName: string)
        if _cardFrame then
            local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
            if backdrop then
                TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 1 }, 0.2)
            end
            TweenUtil.play(_cardFrame, "Smooth", {
                Size = UDim2.new(0, 500, 0, 360),
                Position = UDim2.new(0.5, -250, 0.5, -180),
                BackgroundTransparency = 0.8,
            }, 0.2)
            task.delay(0.2, function()
                if _screenGui then _screenGui.Enabled = false end
                SignalBus:Fire(eventName)
            end)
        else
            if _screenGui then _screenGui.Enabled = false end
            SignalBus:Fire(eventName)
        end
    end

    playBtn.Activated:Connect(function()
        dismissAndFire("PlayAgainRequested")
    end)

    lobbyBtn.Activated:Connect(function()
        dismissAndFire("ReturnLobbyRequested")
    end)
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function MatchRewardUI.init()
    if _initialized then return end
    _initialized = true
    buildScreen()

    SignalBus:Connect(Enums.Signal.MatchRewardsReceived, function(rewardData: table)
        MatchRewardUI.playPresentation(rewardData)
    end)
    print("[MatchRewardUI] Initialized.")
end

function MatchRewardUI.close()
    if _screenGui and _cardFrame then
        local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
        if backdrop then
            TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 1 }, 0.2)
        end
        TweenUtil.play(_cardFrame, "Smooth", {
            Size = UDim2.new(0, 500, 0, 360),
            Position = UDim2.new(0.5, -250, 0.5, -180),
            BackgroundTransparency = 0.8,
        }, 0.2)
        task.delay(0.2, function()
            if _screenGui then _screenGui.Enabled = false end
        end)
    elseif _screenGui then
        _screenGui.Enabled = false
    end
end

return MatchRewardUI
