local target = game.StarterPlayer.StarterPlayerScripts.UI.LobbyGUI
if not target then
    local parent = game.StarterPlayer.StarterPlayerScripts.UI
    target = Instance.new("ModuleScript")
    target.Name = "LobbyGUI"
    target.Parent = parent
end
target.Source = [====[
--[[
    LobbyGUI.client.lua
    ══════════════════════════════════════════════════════════════════
    Programmatically constructs ALL ScreenGui instances that make up
    the Lobby HUD. Called once by LobbyController before any UI
    controllers are initialised.

    Creates:
      • LobbyHUD         — main HUD screen
        └─ ProfilePanel  — avatar + username + level badge (top-left)
        └─ StatsBar      — coins / wins / rank row (top-centre)
        └─ ButtonTray    — vertical button column (right side)
        └─ SettingsButton
      • LeaderboardPanel — four-column leaderboard sheet
      • QueuePanel       — queue station dialog (hidden by default)
      • NotificationFrame — toast container (bottom-centre)

    HUD design is dark-navy + gold theme matching the arena aesthetic.
    Uses Google Font Inter (Gotham on Roblox).

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > LobbyGUI
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LobbyGUI  = {}
local _built    = false

-- ─── Helpers ──────────────────────────────────────────────────────────────────
local GOLD  = Color3.fromRGB(255, 215, 0)
local NAVY  = Color3.fromRGB(10,  20,  55)
local DARK  = Color3.fromRGB(8,   14,  38)
local WHITE = Color3.fromRGB(240, 240, 240)
local GREEN = Color3.fromRGB(52,  170, 85)

local function tween(instance: Instance, duration: number, properties: table)
    TweenService:Create(instance, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties):Play()
end

local function frame(parent, name, size, pos, bgColor, transparency)
    local f = Instance.new("Frame")
    f.Name = name; f.Size = size; f.Position = pos or UDim2.new(0,0,0,0)
    f.BackgroundColor3 = bgColor or NAVY
    f.BackgroundTransparency = transparency or 0
    f.BorderSizePixel = 0; f.Parent = parent; return f
end

local function canvasGroup(parent, name, size, pos, bgColor, transparency)
    local cg = Instance.new("CanvasGroup")
    cg.Name = name; cg.Size = size; cg.Position = pos or UDim2.new(0,0,0,0)
    cg.BackgroundColor3 = bgColor or NAVY
    cg.BackgroundTransparency = transparency or 0
    cg.GroupTransparency = 0
    cg.BorderSizePixel = 0; cg.Parent = parent; return cg
end

local function label(parent, name, text, size, pos, color, font, xAlign)
    local l = Instance.new("TextLabel")
    l.Name = name; l.Size = size; l.Position = pos or UDim2.new(0,0,0,0)
    l.BackgroundTransparency = 1; l.Text = text
    l.TextColor3 = color or WHITE; l.Font = font or Enum.Font.GothamBold
    l.TextScaled = true
    l.TextXAlignment = xAlign or Enum.TextXAlignment.Center
    l.Parent = parent; return l
end

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 10)
    c.Parent = parent; return c
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or GOLD; s.Thickness = thickness or 1.5
    s.Transparency = 0.4; s.Parent = parent; return s
end

local function button(parent, name, text, size, pos, bgColor, textColor)
    local btn = Instance.new("TextButton")
    btn.Name = name; btn.Size = size; btn.Position = pos or UDim2.new(0,0,0,0)
    btn.BackgroundColor3 = bgColor or GOLD
    btn.TextColor3 = textColor or DARK
    btn.Font = Enum.Font.GothamBold; btn.TextScaled = true
    btn.Text = text; btn.BorderSizePixel = 0
    btn.AutoButtonColor = false; btn.Parent = parent; return btn
end

local function makeGui(name, zIndex, inset)
    local sg = Instance.new("ScreenGui")
    sg.Name = name; sg.ResetOnSpawn = false
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.IgnoreGuiInset = inset or false
    sg.DisplayOrder = zIndex or 0
    sg.Parent = LocalPlayer.PlayerGui
    return sg
end

-- ─── Build LobbyHUD ───────────────────────────────────────────────────────────
local function buildLobbyHUD()
    local sg = makeGui("LobbyHUD", 10)

    -- ── Profile Panel (top-left) ─────────────────────────────────────────────
    local profile = frame(sg, "ProfilePanel",
        UDim2.new(0, 240, 0, 80),
        UDim2.new(0, 14, 0, 14),
        DARK, 0.12)
    corner(profile, 14)
    stroke(profile, GOLD, 1.5)

    -- Avatar image placeholder
    local avatar = Instance.new("ImageLabel")
    avatar.Name = "Avatar"
    avatar.Size = UDim2.new(0, 56, 0, 56)
    avatar.Position = UDim2.new(0, 8, 0.5, -28)
    avatar.BackgroundColor3 = Color3.fromRGB(50, 60, 90)
    avatar.Image = ""   -- Populated by HUDController with thumbnail URL
    avatar.Parent = profile
    corner(avatar, 28)
    stroke(avatar, GOLD, 1.5)

    label(profile, "Username", "CricketPlayer", UDim2.new(0.6, 0, 0.45, 0),
        UDim2.new(0.28, 0, 0.05, 0), WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Left)

    -- Level badge
    local lvlBadge = frame(profile, "LevelBadge",
        UDim2.new(0, 70, 0, 24), UDim2.new(0.28, 0, 0.55, 0),
        Color3.fromRGB(255, 165, 0), 0)
    corner(lvlBadge, 6)
    label(lvlBadge, "LevelText", "⭐ LVL 1", UDim2.new(1,0,1,0), UDim2.new(), DARK, Enum.Font.GothamBold)

    -- Phase 6: VIP badge (hidden by default; shown by HUDController when VIP detected)
    local vipBadge = frame(profile, "VIPBadge",
        UDim2.new(0, 60, 0, 22), UDim2.new(0.28, 0, 0.55, 0),
        GOLD, 0)
    vipBadge.Visible = false
    corner(vipBadge, 5)
    label(vipBadge, "VIPLabel", "[VIP]", UDim2.new(1,0,1,0), UDim2.new(), DARK, Enum.Font.GothamBold)

    -- ── Stats Bar (top-centre) ────────────────────────────────────────────────
    local statsBar = frame(sg, "StatsBar",
        UDim2.new(0, 340, 0, 50),
        UDim2.new(0.5, -170, 0, 14),
        DARK, 0.12)
    corner(statsBar, 12)
    stroke(statsBar, GOLD, 1.2)

    local stats = {
        { icon = "🪙", id = "Coins",  val = "0"      },
        { icon = "🏅", id = "Wins",   val = "0 Wins" },
        { icon = "⭐", id = "Rank",   val = "Rookie"  },
    }
    local statW = 1 / #stats
    for i, s in ipairs(stats) do
        local sf = frame(statsBar, s.id .. "Stat",
            UDim2.new(statW, -4, 1, -8),
            UDim2.new((i-1)*statW, 2, 0, 4),
            Color3.new(0,0,0), 1)
        label(sf, "StatIcon", s.icon, UDim2.new(0.3, 0, 1, 0),
            UDim2.new(0,4,0,0), WHITE, Enum.Font.GothamBold)
        label(sf, "StatValue", s.val, UDim2.new(0.7, 0, 1, 0),
            UDim2.new(0.3,0,0,0), GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
    end

    -- ── Button Tray (right side, vertical) ───────────────────────────────────
    local BTN_DATA = {
        { id = "PlayBtn",           text = "▶  PLAY",            color = GREEN },
        { id = "PremiumShopBtn",    text = "💎  PREMIUM SHOP",    color = Color3.fromRGB(140, 80, 20) },
        { id = "LuckySpinBtn",      text = "🎰  LUCKY SPIN",      color = Color3.fromRGB(160, 40, 140) },
        { id = "ShopBtn",           text = "🛒  SHOP",            color = Color3.fromRGB(80,80,140) },
        { id = "InventoryBtn",      text = "🎒  INVENTORY",       color = Color3.fromRGB(60,100,60) },
        { id = "MissionsBtn",       text = "🎯  MISSIONS",        color = Color3.fromRGB(150,80,40) },
        { id = "AchievementsBtn",   text = "🏆  ACHIEVEMENTS",   color = Color3.fromRGB(160,120,30) },
        { id = "DailyBtn",          text = "🎁  DAILY REWARD",   color = Color3.fromRGB(180,80,20) },
        { id = "LeaderboardBtn",    text = "🏅  LEADERBOARD",    color = Color3.fromRGB(40,60,120) },
        { id = "SettingsBtn",       text = "⚙  SETTINGS",       color = Color3.fromRGB(60,60,80) },
    }
    local BTN_H = 36
    local BTN_GAP = 4
    local TRAY_H = #BTN_DATA * (BTN_H + BTN_GAP) - BTN_GAP

    local tray = frame(sg, "ButtonTray",
        UDim2.new(0, 175, 0, TRAY_H),
        UDim2.new(1, -190, 0.5, -TRAY_H/2),
        Color3.new(0,0,0), 1)

    for i, bd in ipairs(BTN_DATA) do
        local yOff = (i-1) * (BTN_H + BTN_GAP)
        local btn3 = button(tray, bd.id, bd.text,
            UDim2.new(1, 0, 0, BTN_H),
            UDim2.new(0, 0, 0, yOff),
            bd.color, WHITE)
        corner(btn3, 10)
        stroke(btn3, Color3.fromRGB(255,255,255), 1)

        -- Hover animation
        btn3.MouseEnter:Connect(function()
            TweenService_lite(btn3, 0.15, { BackgroundTransparency = 0.25 })
        end)
        btn3.MouseLeave:Connect(function()
            TweenService_lite(btn3, 0.15, { BackgroundTransparency = 0 })
        end)

        -- Phase 6: wire buttons
        if bd.id == "PremiumShopBtn" then
            btn3.Activated:Connect(function()
                SignalBus:Fire(Enums.Signal.OpenRobuxShopUI)
            end)
        elseif bd.id == "LuckySpinBtn" then
            btn3.Activated:Connect(function()
                SignalBus:Fire(Enums.Signal.OpenLuckySpinUI)
            end)
        end
    end

    return sg
end

-- Tiny local tween helper (avoid circular require of TweenUtil)
local _TS = game:GetService("TweenService")
function TweenService_lite(inst, t, goals)
    _TS:Create(inst, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals):Play()
end

-- ─── Build LeaderboardPanel ───────────────────────────────────────────────────
local function buildLeaderboardPanel()
    local sg = makeGui("LeaderboardPanel", 20)
    sg.Enabled = false   -- hidden by default; toggled by LeaderboardUIController

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 800, 0, 500),
        UDim2.new(0.5, -400, 0.5, -250),
        DARK, 0.06)
    corner(bg, 18)
    stroke(bg, GOLD, 2)

    label(bg, "Title", "🏅  LEADERBOARDS",
        UDim2.new(1,0,0,50), UDim2.new(0,0,0,0),
        GOLD, Enum.Font.GothamBold)

    local boards = {
        { id = "TopWins",     label = "🏅 Top Wins" },
        { id = "TopRank",     label = "⭐ Top Rank" },
        { id = "HighestLevel",label = "📈 Highest Level" },
        { id = "TopCoins",    label = "🪙 Top Coins" },
    }
    local colW = 1 / #boards
    for i, b in ipairs(boards) do
        local col = frame(bg, b.id .. "Col",
            UDim2.new(colW, -8, 1, -60),
            UDim2.new((i-1)*colW, 4, 0, 54),
            Color3.fromRGB(12, 20, 50), 0.1)
        corner(col, 10)
        label(col, "ColTitle", b.label,
            UDim2.new(1,0,0,38), UDim2.new(0,0,0,0),
            GOLD, Enum.Font.GothamBold)
        -- Rows (populated by LeaderboardUIController)
        local rowsFrame = frame(col, "Rows",
            UDim2.new(1,0,1,-42), UDim2.new(0,0,0,42),
            Color3.new(0,0,0), 1)
        for j=1,5 do
            local rowH = 1/5
            local rowBg = frame(rowsFrame, "Row"..j,
                UDim2.new(1,0,rowH,-2), UDim2.new(0,0,(j-1)*rowH,1),
                j%2==0 and Color3.fromRGB(18,30,65) or Color3.fromRGB(14,24,55), 0)
            label(rowBg,"Rank","#"..j, UDim2.new(0.15,0,1,0),UDim2.new(0,2,0,0),
                j<=3 and GOLD or Color3.fromRGB(180,180,180), Enum.Font.GothamBold)
            label(rowBg,"Name","---", UDim2.new(0.6,0,1,0),UDim2.new(0.15,0,0,0),
                WHITE, Enum.Font.Gotham, Enum.TextXAlignment.Left)
            label(rowBg,"Value","0", UDim2.new(0.25,0,1,0),UDim2.new(0.75,0,0,0),
                GOLD, Enum.Font.GothamBold)
        end
    end

    -- Close button
    local closeBtn = button(bg, "CloseBtn", "✕",
        UDim2.new(0, 40, 0, 40), UDim2.new(1, -46, 0, 8),
        Color3.fromRGB(180,40,40), WHITE)
    corner(closeBtn, 8)

    return sg
end

-- ─── Build QueuePanel ─────────────────────────────────────────────────────────
local function buildQueuePanel()
    local sg = makeGui("QueuePanel", 15)
    sg.Enabled = false

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 420, 0, 280),
        UDim2.new(0.5, -210, 0.5, -140),
        DARK, 0.08)
    corner(bg, 18)
    stroke(bg, Color3.fromRGB(52,200,90), 2)

    label(bg,"Title","🏏 JOIN QUEUE",
        UDim2.new(1,0,0,50),UDim2.new(0,0,0,8),GOLD,Enum.Font.GothamBold)
    label(bg,"QueueName","Ranked 1v1",
        UDim2.new(1,0,0,40),UDim2.new(0,0,0,58),WHITE,Enum.Font.GothamBold)
    label(bg,"StatusText","Finding your match...",
        UDim2.new(1,0,0,30),UDim2.new(0,0,0,108),Color3.fromRGB(180,180,180),Enum.Font.Gotham)
    label(bg,"CountdownText","⏱  --:--",
        UDim2.new(1,0,0,44),UDim2.new(0,0,0,140),GOLD,Enum.Font.GothamBold)

    local joinBtn = button(bg,"JoinBtn","▶ JOIN NOW",
        UDim2.new(0.8,0,0,48),UDim2.new(0.1,0,1,-62),Color3.fromRGB(52,200,90),WHITE)
    corner(joinBtn,12)
    local closeBtn2 = button(bg,"CloseBtn","Cancel",
        UDim2.new(0.4,0,0,32),UDim2.new(0.3,0,1,-26),Color3.fromRGB(100,30,30),WHITE)
    corner(closeBtn2,8)

    return sg
end

-- ─── Build NotificationFrame ──────────────────────────────────────────────────
local function buildNotificationFrame()
    local sg = makeGui("NotificationFrame", 100, true)

    local container = frame(sg,"Container",
        UDim2.new(0,360,0,400),
        UDim2.new(0.5,-180,1,-420),
        Color3.new(0,0,0),1)

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    layout.Padding = UDim.new(0,8)
    layout.Parent = container

    return sg
end

-- ─── Build MatchFoundPanel ───────────────────────────────────────────────────────
local function buildMatchFoundPanel()
    local sg = makeGui("MatchFoundPanel", 50)
    sg.Enabled = false

    local overlay = frame(sg, "Overlay",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        Color3.fromRGB(0, 0, 0), 0.5)

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 460, 0, 320),
        UDim2.new(0.5, -230, 0.5, -160),
        DARK, 0.05)
    corner(bg, 20)
    stroke(bg, GOLD, 2.5)

    label(bg, "Title", "⚡ MATCH FOUND!",
        UDim2.new(1, 0, 0, 50), UDim2.new(0, 0, 0, 12), GOLD, Enum.Font.GothamBold)

    -- Opponent Section
    local oppFrame = frame(bg, "OpponentFrame",
        UDim2.new(0.88, 0, 0, 90), UDim2.new(0.06, 0, 0, 64),
        Color3.fromRGB(14, 24, 60), 0)
    corner(oppFrame, 12)
    stroke(oppFrame, Color3.fromRGB(80, 140, 245), 1.2)

    local oppAvatar = Instance.new("ImageLabel")
    oppAvatar.Name = "OpponentAvatar"
    oppAvatar.Size = UDim2.new(0, 64, 0, 64)
    oppAvatar.Position = UDim2.new(0, 12, 0.5, -32)
    oppAvatar.BackgroundColor3 = Color3.fromRGB(40, 50, 80)
    oppAvatar.Image = ""
    oppAvatar.Parent = oppFrame
    corner(oppAvatar, 32)
    stroke(oppAvatar, GOLD, 1.5)

    label(oppFrame, "OpponentTitle", "VS OPPONENT", UDim2.new(0.65, 0, 0.3, 0),
        UDim2.new(0.28, 0, 0.15, 0), Color3.fromRGB(180, 180, 200), Enum.Font.GothamBold, Enum.TextXAlignment.Left)

    label(oppFrame, "OpponentName", "Challenger", UDim2.new(0.65, 0, 0.45, 0),
        UDim2.new(0.28, 0, 0.42, 0), WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Left)

    -- Countdown ring / bar
    local timerBarBg = frame(bg, "TimerBarBg",
        UDim2.new(0.88, 0, 0, 14), UDim2.new(0.06, 0, 0, 166),
        Color3.fromRGB(20, 25, 45), 0)
    corner(timerBarBg, 7)

    local timerBarFill = frame(timerBarBg, "TimerBarFill",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        GOLD, 0)
    corner(timerBarFill, 7)

    label(bg, "CountdownText", "⏱  10s to accept",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 184), GOLD, Enum.Font.GothamBold)

    -- Action Buttons
    local acceptBtn = button(bg, "AcceptBtn", "✓  ACCEPT",
        UDim2.new(0.42, 0, 0, 52), UDim2.new(0.06, 0, 1, -68),
        GREEN, WHITE)
    corner(acceptBtn, 14)

    local declineBtn = button(bg, "DeclineBtn", "✕  DECLINE",
        UDim2.new(0.42, 0, 0, 52), UDim2.new(0.52, 0, 1, -68),
        Color3.fromRGB(180, 40, 40), WHITE)
    corner(declineBtn, 14)

    return sg
end

-- ─── Build LoadingScreenPanel ───────────────────────────────────────────────────
local function buildLoadingScreenPanel()
    local sg = makeGui("LoadingScreenPanel", 200, true)
    sg.Enabled = false

    local bg = frame(sg, "BG",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        DARK, 0)

    -- Ambient background glow accent
    local glow = frame(bg, "Glow",
        UDim2.new(0, 600, 0, 600), UDim2.new(0.5, -300, 0.5, -300),
        Color3.fromRGB(15, 30, 80), 0.5)
    corner(glow, 300)

    -- Match Type Header
    label(bg, "MatchTypeHeader", "🏆 RANKED 1v1",
        UDim2.new(1, 0, 0, 50), UDim2.new(0, 0, 0.1, 0),
        GOLD, Enum.Font.GothamBold)

    -- Opponent Card
    local card = frame(bg, "OpponentCard",
        UDim2.new(0, 480, 0, 140), UDim2.new(0.5, -240, 0.22, 0),
        Color3.fromRGB(12, 20, 50), 0)
    corner(card, 16)
    stroke(card, GOLD, 2)

    local oppAvatar = Instance.new("ImageLabel")
    oppAvatar.Name = "OpponentAvatar"
    oppAvatar.Size = UDim2.new(0, 100, 0, 100)
    oppAvatar.Position = UDim2.new(0, 20, 0.5, -50)
    oppAvatar.BackgroundColor3 = Color3.fromRGB(30, 40, 70)
    oppAvatar.Image = ""
    oppAvatar.Parent = card
    corner(oppAvatar, 50)
    stroke(oppAvatar, GOLD, 2)

    label(card, "VSTitle", "VERSUS", UDim2.new(0.6, 0, 0.3, 0),
        UDim2.new(0.32, 0, 0.18, 0), Color3.fromRGB(180, 180, 200), Enum.Font.GothamBold, Enum.TextXAlignment.Left)

    label(card, "OpponentName", "Challenger", UDim2.new(0.6, 0, 0.45, 0),
        UDim2.new(0.32, 0, 0.45, 0), WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Left)

    -- Loading Bar & Status
    local barBg = frame(bg, "LoadingBarBg",
        UDim2.new(0, 500, 0, 16), UDim2.new(0.5, -250, 0.58, 0),
        Color3.fromRGB(20, 30, 60), 0)
    corner(barBg, 8)

    local barFill = frame(barBg, "LoadingBarFill",
        UDim2.new(0, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        GREEN, 0)
    corner(barFill, 8)

    label(bg, "StatusText", "Reserving private match server...",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0.62, 0),
        WHITE, Enum.Font.Gotham)

    -- Tips Box
    local tipsBox = frame(bg, "TipsBox",
        UDim2.new(0, 600, 0, 70), UDim2.new(0.5, -300, 0.76, 0),
        Color3.fromRGB(10, 16, 40), 0.3)
    corner(tipsBox, 12)
    stroke(tipsBox, Color3.fromRGB(60, 80, 120), 1)

    label(tipsBox, "TipTitle", "💡 PRO TIP", UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 6), GOLD, Enum.Font.GothamBold)
    label(tipsBox, "TipText", "Predicting your opponent's number pattern is key!",
        UDim2.new(0.92, 0, 0, 34), UDim2.new(0.04, 0, 0, 30), WHITE, Enum.Font.Gotham, Enum.TextXAlignment.Center)

    return sg
end

-- ─── Build ResultsPanel ────────────────────────────────────────────────────────
local function buildResultsPanel()
    local sg = makeGui("ResultsPanel", 150)
    sg.Enabled = false

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 500, 0, 360),
        UDim2.new(0.5, -250, 0.5, -180),
        DARK, 0.05)
    corner(bg, 20)
    stroke(bg, GOLD, 2.5)

    label(bg, "Title", "🏆 MATCH FINISHED!",
        UDim2.new(1, 0, 0, 60), UDim2.new(0, 0, 0, 10), GOLD, Enum.Font.GothamBold)

    label(bg, "WinnerText", "CricketPlayer Won!",
        UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 80), WHITE, Enum.Font.GothamBold)

    local playAgainBtn = button(bg, "PlayAgainBtn", "🔄  PLAY AGAIN",
        UDim2.new(0.8, 0, 0, 54), UDim2.new(0.1, 0, 0, 160), GREEN, WHITE)
    corner(playAgainBtn, 14)

    local returnLobbyBtn = button(bg, "ReturnLobbyBtn", "🏛  RETURN TO LOBBY",
        UDim2.new(0.8, 0, 0, 46), UDim2.new(0.1, 0, 0, 230), Color3.fromRGB(60, 60, 90), WHITE)
    corner(returnLobbyBtn, 12)

    return sg
end

-- ─── Build PartyPanel ─────────────────────────────────────────────────────────
local function buildPartyPanel()
    local sg = makeGui("PartyPanel", 25)
    sg.Enabled = false

    local bg = frame(sg, "BG",
        UDim2.new(0, 240, 0, 180),
        UDim2.new(0, 14, 0.35, 0),
        DARK, 0.15)
    corner(bg, 12)
    stroke(bg, Color3.fromRGB(80, 160, 255), 1.5)

    label(bg, "Title", "👥 PARTY LOBBY",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 6), Color3.fromRGB(80, 160, 255), Enum.Font.GothamBold)

    label(bg, "MemberList", "1/2 Members",
        UDim2.new(1, 0, 0, 80), UDim2.new(0, 0, 0, 40), WHITE, Enum.Font.Gotham)

    local leaveBtn = button(bg, "LeavePartyBtn", "Leave Party",
        UDim2.new(0.8, 0, 0, 32), UDim2.new(0.1, 0, 1, -40), Color3.fromRGB(160, 40, 40), WHITE)
    corner(leaveBtn, 8)

    return sg
end

-- ─── Build ModeSelectPanel ───────────────────────────────────────────────────
-- Phase 5: Shown when player clicks PLAY. Lets them choose Ranked 1v1, 2v2, 3v3, or Practice.
local function buildModeSelectPanel()
    local sg = makeGui("ModeSelectPanel", 30)
    sg.Enabled = false

    local overlay = frame(sg, "Overlay",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        Color3.fromRGB(0, 0, 0), 0.45)

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 500, 0, 420),
        UDim2.new(0.5, -250, 0.5, -210),
        DARK, 0.06)
    corner(bg, 20)
    stroke(bg, GOLD, 2)

    label(bg, "Title", "🏏 SELECT MATCH MODE",
        UDim2.new(1, 0, 0, 50), UDim2.new(0, 0, 0, 8), GOLD, Enum.Font.GothamBold)

    local MODES = {
        { id="Ranked",   text="🏆 RANKED 1v1",    sub="Solo · MMR-Based · Placements",     color=Color3.fromRGB(220,160,0),   yOff=60  },
        { id="Team2v2",  text="🔥 TEAM 2v2",       sub="Quick Match · 2 vs 2 · Non-Ranked", color=Color3.fromRGB(40,140,220),  yOff=155 },
        { id="Team3v3",  text="⚡ TEAM 3v3",       sub="Quick Match · 3 vs 3 · Non-Ranked", color=Color3.fromRGB(140,60,220),  yOff=250 },
        { id="Practice",text="🎯 PRACTICE NETS",   sub="vs CPU Bot · No Stats",             color=Color3.fromRGB(40,140,60),   yOff=345 },
    }

    for _, modeData in ipairs(MODES) do
        local modeBtn = button(bg, "Mode_" .. modeData.id, modeData.text,
            UDim2.new(0.88, 0, 0, 72),
            UDim2.new(0.06, 0, 0, modeData.yOff),
            modeData.color, WHITE)
        corner(modeBtn, 14)
        stroke(modeBtn, Color3.fromRGB(255, 255, 255), 1)

        local subLabel = Instance.new("TextLabel")
        subLabel.Size = UDim2.new(0.7, 0, 0.35, 0)
        subLabel.Position = UDim2.new(0, 12, 0.58, 0)
        subLabel.BackgroundTransparency = 1
        subLabel.Text = modeData.sub
        subLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
        subLabel.Font = Enum.Font.Gotham
        subLabel.TextScaled = true
        subLabel.TextXAlignment = Enum.TextXAlignment.Left
        subLabel.Parent = modeBtn

        modeBtn.MouseEnter:Connect(function()
            tween(modeBtn, 0.12, { BackgroundTransparency = 0.25 })
        end)
        modeBtn.MouseLeave:Connect(function()
            tween(modeBtn, 0.12, { BackgroundTransparency = 0 })
        end)
    end

    local closeBtn = button(bg, "CloseBtn", "✕",
        UDim2.new(0, 40, 0, 40), UDim2.new(1, -46, 0, 8),
        Color3.fromRGB(180,40,40), WHITE)
    corner(closeBtn, 8)

    return sg
end

-- ─── Build TeamReadyPanel ────────────────────────────────────────────────────
-- Phase 5: Shown when a team match is assembled. Shows team A and team B slots with ready state.
local function buildTeamReadyPanel()
    local sg = makeGui("TeamReadyPanel", 40)
    sg.Enabled = false

    local overlay = frame(sg, "Overlay",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        Color3.fromRGB(0, 0, 0), 0.5)

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 620, 0, 380),
        UDim2.new(0.5, -310, 0.5, -190),
        DARK, 0.05)
    corner(bg, 20)
    stroke(bg, Color3.fromRGB(52, 180, 255), 2.5)

    label(bg, "Title", "⚡ MATCH FOUND!",
        UDim2.new(1, 0, 0, 46), UDim2.new(0, 0, 0, 6), GOLD, Enum.Font.GothamBold)
    label(bg, "Countdown", "Starting in: 30s",
        UDim2.new(1, 0, 0, 28), UDim2.new(0, 0, 0, 50), Color3.fromRGB(200, 200, 200), Enum.Font.Gotham)

    -- Team A column
    local teamACol = frame(bg, "TeamACol",
        UDim2.new(0.44, 0, 1, -100), UDim2.new(0.03, 0, 0, 82),
        Color3.fromRGB(20, 40, 80), 0.1)
    corner(teamACol, 12)
    stroke(teamACol, Color3.fromRGB(52, 140, 255), 1)
    label(teamACol, "TeamALabel", "🔵 TEAM A",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 4), Color3.fromRGB(52, 180, 255), Enum.Font.GothamBold)

    -- Slot container inside TeamACol
    local teamAFrame = frame(teamACol, "TeamAFrame",
        UDim2.new(1, 0, 1, -34), UDim2.new(0, 0, 0, 34),
        Color3.new(0,0,0), 1)

    -- Team B column
    local teamBCol = frame(bg, "TeamBCol",
        UDim2.new(0.44, 0, 1, -100), UDim2.new(0.53, 0, 0, 82),
        Color3.fromRGB(60, 20, 20), 0.1)
    corner(teamBCol, 12)
    stroke(teamBCol, Color3.fromRGB(220, 80, 60), 1)
    label(teamBCol, "TeamBLabel", "🔴 TEAM B",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 4), Color3.fromRGB(220, 100, 80), Enum.Font.GothamBold)

    local teamBFrame = frame(teamBCol, "TeamBFrame",
        UDim2.new(1, 0, 1, -34), UDim2.new(0, 0, 0, 34),
        Color3.new(0,0,0), 1)

    local readyBtn = button(bg, "ReadyBtn", "✓ READY!",
        UDim2.new(0.4, 0, 0, 46), UDim2.new(0.3, 0, 1, -56),
        GREEN, WHITE)
    corner(readyBtn, 14)

    return sg
end

-- ─── Build RankUpdatePanel ───────────────────────────────────────────────────
-- Phase 5: Post-ranked match popup showing MMR change and rank change.
local function buildRankUpdatePanel()
    local sg = makeGui("RankUpdatePanel", 120)
    sg.Enabled = false

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 420, 0, 320),
        UDim2.new(0.5, -210, 0.5, -160),
        DARK, 0.05)
    corner(bg, 20)
    stroke(bg, GOLD, 2.5)

    label(bg, "ResultLabel", "✓ VICTORY",
        UDim2.new(1, 0, 0, 60), UDim2.new(0, 0, 0, 10), Color3.fromRGB(52, 200, 90), Enum.Font.GothamBold)

    label(bg, "MMRChange", "+25 MMR",
        UDim2.new(1, 0, 0, 70), UDim2.new(0, 0, 0, 72), GOLD, Enum.Font.GothamBold)

    label(bg, "NewMMRLabel", "Total MMR: 1025",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 148), Color3.fromRGB(180, 180, 200), Enum.Font.Gotham)

    -- Rank change display (hidden unless rank changed)
    local rankChangeFrame = frame(bg, "RankChangeFrame",
        UDim2.new(0.88, 0, 0, 50), UDim2.new(0.06, 0, 0, 188),
        Color3.fromRGB(20, 30, 60), 0)
    corner(rankChangeFrame, 10)
    rankChangeFrame.Visible = false

    label(rankChangeFrame, "OldRank", "🟤 Bronze",
        UDim2.new(0.35, 0, 1, 0), UDim2.new(0, 0, 0, 0), Color3.fromRGB(180, 120, 60), Enum.Font.GothamBold)
    label(rankChangeFrame, "Arrow", "→",
        UDim2.new(0.2, 0, 1, 0), UDim2.new(0.38, 0, 0, 0), GOLD, Enum.Font.GothamBold)
    label(rankChangeFrame, "NewRank", "⚪ Silver",
        UDim2.new(0.42, 0, 1, 0), UDim2.new(0.58, 0, 0, 0), Color3.fromRGB(200, 200, 200), Enum.Font.GothamBold)

    label(bg, "PlacementLabel", "Placement Match",
        UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 254), Color3.fromRGB(150, 150, 200), Enum.Font.Gotham)

    local closeBtn = button(bg, "CloseBtn", "✕",
        UDim2.new(0, 40, 0, 40), UDim2.new(1, -46, 0, 8),
        Color3.fromRGB(180,40,40), WHITE)
    corner(closeBtn, 8)

    return sg
end

-- ─── Build TeamCommPanel ─────────────────────────────────────────────────────
-- Phase 5: Quick-chat buttons during team matches. Visible only to teammates.
local function buildTeamCommPanel()
    local sg = makeGui("TeamCommPanel", 55)
    sg.Enabled = false

    local bg = frame(sg, "BG",
        UDim2.new(0, 200, 0, 360),
        UDim2.new(0, 14, 0.5, -180),
        DARK, 0.1)
    corner(bg, 14)
    stroke(bg, Color3.fromRGB(52, 180, 255), 1.5)

    label(bg, "Title", "👥 TEAM CHAT",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 4), Color3.fromRGB(52, 180, 255), Enum.Font.GothamBold)

    local DEFAULT_TEAM_COMM = {
        { Id = "go_big",     Text = "GO BIG!",      Icon = "💥" },
        { Id = "play_safe",  Text = "PLAY SAFE!",   Icon = "🛡️" },
        { Id = "your_call",  Text = "YOUR CALL!",   Icon = "👋" },
        { Id = "nice",       Text = "NICE!",         Icon = "👏" },
        { Id = "good_one",   Text = "GOOD ONE!",    Icon = "🎯" },
        { Id = "we_got_this",Text = "WE GOT THIS!", Icon = "💪" },
        { Id = "focus",      Text = "FOCUS!",        Icon = "🎯" },
        { Id = "good_luck",  Text = "GOOD LUCK!",   Icon = "🍀" },
    }
    local comms = (GameConfig and GameConfig.TEAM_COMMUNICATION) or DEFAULT_TEAM_COMM
    for i, comm in ipairs(comms) do
        local yOff = 36 + (i-1) * 40
        local commBtn = button(bg, "Comm_" .. comm.Id, comm.Icon .. "  " .. comm.Text,
            UDim2.new(0.9, 0, 0, 34),
            UDim2.new(0.05, 0, 0, yOff),
            Color3.fromRGB(30, 60, 100), WHITE)
        corner(commBtn, 8)
        commBtn.TextScaled = true
    end

    return sg
end

-- ─── Public Build Function ────────────────────────────────────────────────────
function LobbyGUI.build()
    if _built then return end
    _built = true

    LobbyGUI.HUD            = buildLobbyHUD()
    LobbyGUI.Leaderboard    = buildLeaderboardPanel()
    LobbyGUI.Queue          = buildQueuePanel()
    LobbyGUI.Notifications  = buildNotificationFrame()
    LobbyGUI.MatchFound     = buildMatchFoundPanel()
    LobbyGUI.LoadingScreen  = buildLoadingScreenPanel()
    LobbyGUI.Results        = buildResultsPanel()
    LobbyGUI.Party          = buildPartyPanel()
    -- Phase 5 panels
    LobbyGUI.ModeSelect     = buildModeSelectPanel()
    LobbyGUI.TeamReady      = buildTeamReadyPanel()
    LobbyGUI.RankUpdate     = buildRankUpdatePanel()
    LobbyGUI.TeamComm       = buildTeamCommPanel()

    print("[LobbyGUI] All GUI built (Phase 6: PremiumShopBtn, VIPBadge added).")
end

return LobbyGUI


]====]
return "Synced LobbyGUI"
