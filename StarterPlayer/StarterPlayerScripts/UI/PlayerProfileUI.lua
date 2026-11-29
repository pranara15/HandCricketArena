--[[
    PlayerProfileUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4: Player profile card and inspect modal UI.

    RESPONSIBILITIES:
      • Animated dark-gold profile card
      • Displays Avatar, Username, Level, XP bar, Coins
      • Displays Matches, Wins, Losses, Win Rate %, Highest Score, Streak
      • Displays Total Runs, Total Wickets, Total Balls
      • Displays Equipped Bat, Equipped Title, Equipped Nameplate
      • Can inspect own profile or another player's profile

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > PlayerProfileUI
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local GameConfig  = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local TweenUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local PlayerProfileUI = {}
local _initialized   = false
local _screenGui: ScreenGui? = nil
local _cardFrame: Frame?     = nil

-- ─── UI Factory Helpers ───────────────────────────────────────────────────────
local GOLD  = Color3.fromRGB(255, 215, 0)
local DARK  = Color3.fromRGB(10, 14, 30)
local NAVY  = Color3.fromRGB(16, 24, 52)
local WHITE = Color3.fromRGB(240, 240, 240)
local GREY  = Color3.fromRGB(160, 165, 185)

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
    _screenGui.Name = "PlayerProfileGui"
    _screenGui.ResetOnSpawn = false
    _screenGui.DisplayOrder = 50
    _screenGui.Enabled = false
    _screenGui.Parent = PlayerGui

    -- Dim backdrop (Clicking outside closes profile)
    local backdrop = Instance.new("TextButton")
    backdrop.Name = "Backdrop"
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
    backdrop.BackgroundTransparency = 0.5
    backdrop.Text = ""
    backdrop.AutoButtonColor = false
    backdrop.BorderSizePixel = 0
    backdrop.ZIndex = 1
    backdrop.Parent = _screenGui
    backdrop.Activated:Connect(function()
        PlayerProfileUI.close()
    end)

    -- Card Frame (ZIndex = 2, Active = true absorbs clicks)
    local card = frame(_screenGui, "ProfileCard", UDim2.new(0, 640, 0, 480), UDim2.new(0.5, -320, 0.5, -240), DARK, 0.05)
    card.Active = true
    card.ZIndex = 2
    corner(card, 16)
    stroke(card, GOLD, 2)
    _cardFrame = card

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 36, 0, 36)
    closeBtn.Position = UDim2.new(1, -44, 0, 12)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = GOLD
    closeBtn.TextSize = 20
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(30, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = card
    corner(closeBtn, 18)

    closeBtn.Activated:Connect(function()
        PlayerProfileUI.close()
    end)
end

-- ─── Render Profile Data ──────────────────────────────────────────────────────
local function renderProfile(data: table)
    if not _cardFrame then return end
    _cardFrame:ClearAllChildren()

    -- Re-add Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 36, 0, 36)
    closeBtn.Position = UDim2.new(1, -44, 0, 12)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = GOLD
    closeBtn.TextSize = 20
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(30, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = _cardFrame
    corner(closeBtn, 18)
    closeBtn.Activated:Connect(function() PlayerProfileUI.close() end)

    -- Header Banner / Avatar Section
    local header = frame(_cardFrame, "Header", UDim2.new(1, -32, 0, 100), UDim2.new(0, 16, 0, 16), NAVY, 0.2)
    corner(header, 12)
    stroke(header, GOLD, 1)

    local avatar = Instance.new("ImageLabel")
    avatar.Size = UDim2.new(0, 76, 0, 76)
    avatar.Position = UDim2.new(0, 12, 0.5, -38)
    avatar.BackgroundColor3 = Color3.fromRGB(40, 50, 80)
    avatar.Image = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. tostring(data.UserId or 1) .. "&width=150&height=150&format=png"
    avatar.Parent = header
    corner(avatar, 38)
    stroke(avatar, GOLD, 1.5)

    label(header, "DisplayName", data.DisplayName or "Player", UDim2.new(0.6, 0, 0, 26), UDim2.new(0, 100, 0, 12), WHITE, 20, Enum.TextXAlignment.Left)
    label(header, "Title", "👑 " .. (data.EquippedTitle or "Rookie Striker"), UDim2.new(0.6, 0, 0, 20), UDim2.new(0, 100, 0, 38), GOLD, 14, Enum.TextXAlignment.Left)

    -- Level Bar
    local lvl = data.Level or 1
    local xp = data.Experience or 0
    local lvlXP = _G.LevelManager and _G.LevelManager.getXPForLevel(lvl + 1) or (100 * lvl)
    local xpPct = math.clamp(xp / math.max(1, lvlXP), 0, 1)

    label(header, "LvlText", ("LVL %d (%d / %d XP)"):format(lvl, xp, lvlXP), UDim2.new(0.6, 0, 0, 18), UDim2.new(0, 100, 0, 60), GREY, 12, Enum.TextXAlignment.Left)

    local barBg = frame(header, "XPBarBg", UDim2.new(0, 220, 0, 8), UDim2.new(0, 100, 0, 80), Color3.fromRGB(30, 35, 60), 0)
    corner(barBg, 4)
    local barFill = frame(barBg, "XPBarFill", UDim2.new(xpPct, 0, 1, 0), UDim2.new(), GOLD, 0)
    corner(barFill, 4)

    -- Stats Grid (2 columns x 4 rows)
    local grid = frame(_cardFrame, "StatsGrid", UDim2.new(1, -32, 0, 260), UDim2.new(0, 16, 0, 130), NAVY, 0.4)
    corner(grid, 12)

    local statEntries = {
        { Label = "🪙 Coins",         Value = tostring(data.Coins or 0) },
        { Label = "🏏 Total Matches", Value = tostring(data.TotalMatches or 0) },
        { Label = "🏆 Wins",          Value = tostring(data.Wins or 0) },
        { Label = "❌ Losses",        Value = tostring(data.Losses or 0) },
        { Label = "📈 Win Rate",      Value = (data.WinRate or 0) .. "%" },
        { Label = "🔥 Win Streak",    Value = tostring(data.CurrentWinStreak or 0) },
        { Label = "💥 High Score",    Value = tostring(data.HighestScore or 0) },
        { Label = "🎯 Total Runs",    Value = tostring(data.TotalRuns or 0) },
    }

    local colW = 1 / 2
    local rowH = 1 / 4
    for i, s in ipairs(statEntries) do
        local col = (i - 1) % 2
        local row = math.floor((i - 1) / 2)
        local sf = frame(grid, "Stat_" .. i, UDim2.new(colW, -8, rowH, -6), UDim2.new(col * colW, 4, row * rowH, 3), Color3.fromRGB(20, 28, 55), 0.3)
        corner(sf, 8)
        label(sf, "StatLabel", s.Label, UDim2.new(0.5, 0, 1, 0), UDim2.new(0, 8, 0, 0), GREY, 13, Enum.TextXAlignment.Left)
        label(sf, "StatValue", s.Value, UDim2.new(0.5, -8, 1, 0), UDim2.new(0.5, 0, 0, 0), GOLD, 15, Enum.TextXAlignment.Right)
    end

    -- Equipped Cosmetics Section
    local cosmeticsFrame = frame(_cardFrame, "Cosmetics", UDim2.new(1, -32, 0, 95), UDim2.new(0, 16, 0, 405), NAVY, 0.4)
    corner(cosmeticsFrame, 12)
    label(cosmeticsFrame, "Title", "EQUIPPED COSMETICS", UDim2.new(1, 0, 0, 22), UDim2.new(0, 0, 0, 6), GOLD, 13)

    local equippedBat = (data.EquippedCosmetics and data.EquippedCosmetics.CricketBat) or "Golden Willow"
    local equippedBall = (data.EquippedCosmetics and data.EquippedCosmetics.BallSkin) or "Classic Leather"

    label(cosmeticsFrame, "Bat", "🏏 Bat: " .. equippedBat, UDim2.new(0.5, 0, 0, 24), UDim2.new(0, 12, 0, 32), WHITE, 13, Enum.TextXAlignment.Left)
    label(cosmeticsFrame, "Ball", "🔴 Ball: " .. equippedBall, UDim2.new(0.5, 0, 0, 24), UDim2.new(0.5, 0, 0, 32), WHITE, 13, Enum.TextXAlignment.Left)
    label(cosmeticsFrame, "Nameplate", "🖼️ Frame: " .. (data.EquippedNameplate ~= "" and data.EquippedNameplate or "Standard"), UDim2.new(1, -24, 0, 24), UDim2.new(0, 12, 0, 60), GREY, 13, Enum.TextXAlignment.Left)
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function PlayerProfileUI.init()
    if _initialized then return end
    _initialized = true
    buildScreen()

    SignalBus:Connect(Enums.Signal.OpenProfileCard, function(targetData: table?)
        if targetData then
            PlayerProfileUI.open(targetData)
        else
            -- Fetch own profile via RemoteFunction
            local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
            local ok, profile = Net.invokeServer(Enums.RemoteFunction.GetPlayerProfile)
            if ok and profile then
                PlayerProfileUI.open(profile)
            end
        end
    end)

    SignalBus:Connect(Enums.Signal.ProfileDataUpdated, function(profile: table)
        if _screenGui and _screenGui.Enabled then
            renderProfile(profile)
        end
    end)

    print("[PlayerProfileUI] Initialized.")
end

function PlayerProfileUI.open(profileData: table)
    buildScreen()
    if not _screenGui or not _cardFrame then return end
    renderProfile(profileData)
    _screenGui.Enabled = true

    local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
    if backdrop then
        backdrop.BackgroundTransparency = 1
        TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 0.55 }, 0.25)
    end

    _cardFrame.Size = UDim2.new(0, 500, 0, 460)
    _cardFrame.Position = UDim2.new(0.5, -250, 0.5, -230)
    _cardFrame.BackgroundTransparency = 0.05
    TweenUtil.play(_cardFrame, "Spring", {
        Size = UDim2.new(0, 560, 0, 520),
        Position = UDim2.new(0.5, -280, 0.5, -260),
    }, 0.35)
end

function PlayerProfileUI.close()
    if _screenGui and _cardFrame then
        local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
        if backdrop then
            TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 1 }, 0.2)
        end
        TweenUtil.play(_cardFrame, "Smooth", {
            Size = UDim2.new(0, 500, 0, 460),
            Position = UDim2.new(0.5, -250, 0.5, -230),
            BackgroundTransparency = 0.8,
        }, 0.2)
        task.delay(0.2, function()
            if _screenGui then _screenGui.Enabled = false end
        end)
    end
end

return PlayerProfileUI
