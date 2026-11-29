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
    l.TextColor3 = color or WHITE
    l.Font = font or Enum.Font.BuilderSansBold
    l.RichText = true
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
    btn.Font = Enum.Font.BuilderSansBold
    btn.RichText = true
    btn.TextScaled = true
    btn.Text = text; btn.BorderSizePixel = 0
    btn.AutoButtonColor = false; btn.Parent = parent; return btn
end

local function makeGui(name, zIndex, inset)
    local existing = LocalPlayer.PlayerGui:FindFirstChild(name)
    if existing then
        existing:Destroy()
    end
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
    sg.Enabled = false -- Hidden during camera intro; enabled by HUDController on CameraIntroComplete

    -- ── Profile Panel (top-left) ─────────────────────────────────────────────
    local profile = frame(sg, "ProfilePanel",
        UDim2.new(0, 185, 0, 44),
        UDim2.new(0, 12, 0, 8),
        Color3.fromRGB(12, 14, 26), 0.2)
    corner(profile, 12)
    stroke(profile, GOLD, 1.2)

    -- Avatar image
    local avatar = Instance.new("ImageLabel")
    avatar.Name = "Avatar"
    avatar.Size = UDim2.new(0, 32, 0, 32)
    avatar.Position = UDim2.new(0, 6, 0.5, -16)
    avatar.BackgroundColor3 = Color3.fromRGB(30, 40, 65)
    avatar.Image = ""   -- Populated by HUDController with thumbnail URL
    avatar.Parent = profile
    corner(avatar, 16)
    stroke(avatar, GOLD, 1.2)

    label(profile, "Username", "CricketPlayer",
        UDim2.new(1, -46, 0, 16),
        UDim2.new(0, 42, 0, 4),
        WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Left)

    -- Level badge
    local lvlBadge = frame(profile, "LevelBadge",
        UDim2.new(0, 64, 0, 17),
        UDim2.new(0, 42, 0, 22),
        Color3.fromRGB(255, 165, 0), 0)
    corner(lvlBadge, 5)
    label(lvlBadge, "LevelText", "⭐ LVL 1", UDim2.new(1, 0, 1, 0), UDim2.new(), DARK, Enum.Font.GothamBold)

    -- VIP badge
    local vipBadge = frame(profile, "VIPBadge",
        UDim2.new(0, 48, 0, 17),
        UDim2.new(0, 110, 0, 22),
        GOLD, 0)
    vipBadge.Visible = false
    corner(vipBadge, 5)
    label(vipBadge, "VIPLabel", "[VIP]", UDim2.new(1, 0, 1, 0), UDim2.new(), DARK, Enum.Font.GothamBold)

    -- ── Stats Bar (Centre-Top, aligned beside Roblox TopBar icons) ───────────
    local statsBar = frame(sg, "StatsBar",
        UDim2.new(0, 320, 0, 36),
        UDim2.new(0.5, -160, 0, 8),
        Color3.fromRGB(12, 14, 26), 0.2)
    corner(statsBar, 18)
    stroke(statsBar, GOLD, 1.2)

    local stats = {
        { icon = "💰", id = "Coins",  val = "0",      color = GOLD },
        { icon = "🏅", id = "Wins",   val = "0 Wins", color = WHITE },
        { icon = "⭐", id = "Rank",   val = "Rookie",  color = Color3.fromRGB(100, 200, 255) },
    }
    local statW = 1 / #stats
    for i, s in ipairs(stats) do
        local sf = frame(statsBar, s.id .. "Stat",
            UDim2.new(statW, -4, 1, -4),
            UDim2.new((i - 1) * statW, 2, 0, 2),
            Color3.new(0, 0, 0), 1)
        label(sf, "StatIcon", s.icon, UDim2.new(0, 24, 1, 0),
            UDim2.new(0, 4, 0, 0), WHITE, Enum.Font.GothamBold)
        label(sf, "StatValue", s.val, UDim2.new(1, -30, 1, 0),
            UDim2.new(0, 28, 0, 0), s.color or GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
    end

    -- ── Sleek Gaming Power Dock (Top-Right 2-Row Grid, 100% Free Jump Area) ─
    local BTN_DATA = {
        { id = "PlayBtn",        icon = "🏏", text = "PLAY",      accent = Color3.fromRGB(0, 230, 90),   darkBg = Color3.fromRGB(12, 42, 22),  row = 0, col = 0 },
        { id = "ShopBtn",        icon = "🛒", text = "SHOP",      accent = Color3.fromRGB(160, 70, 255), darkBg = Color3.fromRGB(32, 14, 52),  row = 0, col = 1 },
        { id = "InventoryBtn",   icon = "🎒", text = "ITEMS",     accent = Color3.fromRGB(255, 130, 30), darkBg = Color3.fromRGB(48, 22, 10),  row = 0, col = 2 },
        { id = "LuckySpinBtn",   icon = "🎰", text = "SPIN",      accent = Color3.fromRGB(255, 50, 160), darkBg = Color3.fromRGB(48, 10, 32),  row = 0, col = 3 },
        { id = "MissionsBtn",    icon = "🎯", text = "QUESTS",    accent = Color3.fromRGB(0, 200, 255),  darkBg = Color3.fromRGB(10, 34, 52),  row = 1, col = 0 },
        { id = "DailyBtn",       icon = "🎁", text = "DAILY",     accent = Color3.fromRGB(255, 210, 40), darkBg = Color3.fromRGB(48, 38, 10),  row = 1, col = 1 },
        { id = "SettingsBtn",    icon = "⚙️", text = "SETTINGS",  accent = Color3.fromRGB(150, 170, 200),darkBg = Color3.fromRGB(22, 26, 36),  row = 1, col = 2 },
    }

    local CARD_W = 86
    local CARD_H = 30
    local GAP_X  = 6
    local GAP_Y  = 6
    local TRAY_W = 4 * CARD_W + 3 * GAP_X   -- 362 px
    local TRAY_H = 2 * CARD_H + GAP_Y       -- 66 px

    local tray = frame(sg, "ButtonTray",
        UDim2.new(0, TRAY_W, 0, TRAY_H),
        UDim2.new(1, - (TRAY_W + 12), 0, 50),
        Color3.new(0, 0, 0), 1
    )

    for _, bd in ipairs(BTN_DATA) do
        local posX = bd.col * (CARD_W + GAP_X)
        local posY = bd.row * (CARD_H + GAP_Y)

        local btnCard = Instance.new("TextButton")
        btnCard.Name = bd.id
        btnCard.Size = UDim2.new(0, CARD_W, 0, CARD_H)
        btnCard.Position = UDim2.new(0, posX, 0, posY)
        btnCard.BackgroundColor3 = bd.darkBg
        btnCard.BackgroundTransparency = 0.2
        btnCard.Text = ""
        btnCard.AutoButtonColor = false
        btnCard.BorderSizePixel = 0
        btnCard.Parent = tray
        corner(btnCard, 8)

        local btnStroke = Instance.new("UIStroke")
        btnStroke.Color = bd.accent
        btnStroke.Thickness = 1.5
        btnStroke.Transparency = 0.35
        btnStroke.Parent = btnCard

        -- Icon
        local iconLbl = label(btnCard, "IconLbl", bd.icon,
            UDim2.new(0, 24, 1, 0),
            UDim2.new(0, 4, 0, 0),
            WHITE, Enum.Font.GothamBold
        )
        iconLbl.TextScaled = false
        iconLbl.TextSize = 14

        -- Title text (crisp, single line, no wrapping)
        local txtLbl = label(btnCard, "BtnTitle", bd.text,
            UDim2.new(1, -28, 1, 0),
            UDim2.new(0, 26, 0, 0),
            WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Left
        )
        txtLbl.TextScaled = false
        txtLbl.TextSize = 11

        -- ── Modern Hover & Click Micro-Animations ──────────────────────────
        btnCard.MouseEnter:Connect(function()
            TweenService_lite(btnCard, 0.14, {
                BackgroundTransparency = 0.05,
                BackgroundColor3 = bd.accent:Lerp(bd.darkBg, 0.6)
            })
            TweenService_lite(btnStroke, 0.14, {
                Transparency = 0.0,
                Thickness = 2.0
            })
        end)
        btnCard.MouseLeave:Connect(function()
            TweenService_lite(btnCard, 0.14, {
                BackgroundTransparency = 0.2,
                BackgroundColor3 = bd.darkBg
            })
            TweenService_lite(btnStroke, 0.14, {
                Transparency = 0.35,
                Thickness = 1.5
            })
        end)

        -- Action Dispatches with Logging
        btnCard.Activated:Connect(function()
            print("[LobbyUI] Modern Button Activated: " .. bd.id)

            -- Click punch animation
            TweenService_lite(btnCard, 0.08, { Size = UDim2.new(0, CARD_W - 4, 0, CARD_H - 3) })
            task.delay(0.08, function()
                if btnCard and btnCard.Parent then
                    TweenService_lite(btnCard, 0.1, { Size = UDim2.new(0, CARD_W, 0, CARD_H) })
                end
            end)

            if bd.id == "PlayBtn" then
                local modeSg = LocalPlayer.PlayerGui:FindFirstChild("ModeSelectPanel") :: ScreenGui?
                if modeSg then
                    modeSg.Enabled = true
                else
                    SignalBus:Fire(Enums.Signal.UIToggle, Enums.Panel.Queue, true)
                end
            elseif bd.id == "ShopBtn" then
                SignalBus:Fire(Enums.Signal.OpenShopUI)
            elseif bd.id == "InventoryBtn" then
                SignalBus:Fire(Enums.Signal.OpenInventoryUI)
            elseif bd.id == "LuckySpinBtn" then
                SignalBus:Fire(Enums.Signal.OpenLuckySpinUI)
            elseif bd.id == "MissionsBtn" then
                SignalBus:Fire(Enums.Signal.OpenMissionsUI)
            elseif bd.id == "DailyBtn" then
                SignalBus:Fire(Enums.Signal.OpenDailyRewardUI)
            elseif bd.id == "SettingsBtn" then
                SignalBus:Fire("OpenSettingsUI")
            end
        end)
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
    local sg = makeGui("LeaderboardPanel", 50)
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
        { id = "TopCoins",    label = "💰 Top Coins" },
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
    closeBtn.ZIndex = 30
    closeBtn.Active = true
    corner(closeBtn, 8)
    closeBtn.Activated:Connect(function()
        local uiFolder = LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("UI")
        local LbCtrl = require(uiFolder:WaitForChild("LeaderboardUIController"))
        LbCtrl.close()
    end)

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
-- ─── Build ModeSelectPanel (Racing-Themed Battle Selector) ───────────────────
-- Shown when player clicks PLAY. Lets them choose VS Player or VS Bot.
local function buildModeSelectPanel()
    local sg = makeGui("ModeSelectPanel", 30)
    sg.Enabled = false

    local overlay = frame(sg, "Overlay",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        Color3.fromRGB(4, 6, 14), 0.5)

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 560, 0, 420),
        UDim2.new(0.5, -280, 0.5, -210),
        Color3.fromRGB(10, 15, 28), 0.05)
    corner(bg, 20)

    local bgStroke = stroke(bg, Color3.fromRGB(0, 210, 255), 2.2)

    -- Top racing header bar
    local header = frame(bg, "Header",
        UDim2.new(1, 0, 0, 60), UDim2.new(0, 0, 0, 0),
        Color3.fromRGB(15, 24, 45), 0)
    corner(header, 20)

    label(header, "Title", "🏎️  CHOOSE YOUR BATTLE  🏁",
        UDim2.new(1, -60, 1, 0), UDim2.new(0, 20, 0, 0),
        Color3.fromRGB(0, 240, 255), Enum.Font.GothamBlack, Enum.TextXAlignment.Center)

    -- Card 1: 🏆 RANKED VS REAL PLAYER
    local rankedCard = frame(bg, "RankedCard",
        UDim2.new(0.92, 0, 0, 145),
        UDim2.new(0.04, 0, 0, 80),
        Color3.fromRGB(14, 26, 52), 0.1)
    corner(rankedCard, 14)
    local rStroke = stroke(rankedCard, Color3.fromRGB(0, 200, 255), 1.8)

    local rTag = frame(rankedCard, "Tag",
        UDim2.new(0, 140, 0, 24), UDim2.new(0, 16, 0, 12),
        Color3.fromRGB(0, 120, 255), 0)
    corner(rTag, 6)
    label(rTag, "TagTxt", "🔴 LIVE PVP", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), WHITE, Enum.Font.GothamBold)

    label(rankedCard, "RankedTitle", "🏆  RANKED DUEL (VS PLAYER)",
        UDim2.new(1, -32, 0, 26), UDim2.new(0, 16, 0, 40),
        Color3.fromRGB(255, 225, 60), Enum.Font.GothamBlack, Enum.TextXAlignment.Left)

    label(rankedCard, "RankedDesc", "Battle real players online · Earn Trophies, XP & Coins · ELO Matchmaking",
        UDim2.new(1, -32, 0, 20), UDim2.new(0, 16, 0, 68),
        Color3.fromRGB(190, 210, 240), Enum.Font.Gotham, Enum.TextXAlignment.Left)

    local rankedBtn = button(rankedCard, "Mode_Ranked", "⚡ RACE INTO QUEUE",
        UDim2.new(1, -32, 0, 40), UDim2.new(0, 16, 0, 94),
        Color3.fromRGB(0, 160, 255), WHITE)
    corner(rankedBtn, 10)

    -- Card 2: 🤖 SOLO BATTLE (VS AI BOT)
    local botCard = frame(bg, "BotCard",
        UDim2.new(0.92, 0, 0, 145),
        UDim2.new(0.04, 0, 0, 240),
        Color3.fromRGB(16, 40, 28), 0.1)
    corner(botCard, 14)
    local bStroke = stroke(botCard, Color3.fromRGB(0, 230, 100), 1.8)

    local bTag = frame(botCard, "Tag",
        UDim2.new(0, 140, 0, 24), UDim2.new(0, 16, 0, 12),
        Color3.fromRGB(0, 170, 70), 0)
    corner(bTag, 6)
    label(bTag, "TagTxt", "⚡ INSTANT ACTION", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), WHITE, Enum.Font.GothamBold)

    label(botCard, "BotTitle", "🤖  SOLO BATTLE (VS AI BOT)",
        UDim2.new(1, -32, 0, 26), UDim2.new(0, 16, 0, 40),
        Color3.fromRGB(80, 255, 140), Enum.Font.GothamBlack, Enum.TextXAlignment.Left)

    label(botCard, "BotDesc", "Instant match against Smart AI Bot · No waiting · Practice your batting & bowling",
        UDim2.new(1, -32, 0, 20), UDim2.new(0, 16, 0, 68),
        Color3.fromRGB(190, 240, 210), Enum.Font.Gotham, Enum.TextXAlignment.Left)

    local practiceBtn = button(botCard, "Mode_Practice", "🏁 START BOT BATTLE",
        UDim2.new(1, -32, 0, 40), UDim2.new(0, 16, 0, 94),
        Color3.fromRGB(0, 190, 80), WHITE)
    corner(practiceBtn, 10)

    -- Hover animations on cards
    rankedCard.MouseEnter:Connect(function()
        tween(rankedCard, 0.15, { BackgroundColor3 = Color3.fromRGB(22, 40, 80) })
        tween(rStroke, 0.15, { Thickness = 2.5, Transparency = 0.0 })
    end)
    rankedCard.MouseLeave:Connect(function()
        tween(rankedCard, 0.15, { BackgroundColor3 = Color3.fromRGB(14, 26, 52) })
        tween(rStroke, 0.15, { Thickness = 1.8, Transparency = 0.35 })
    end)

    botCard.MouseEnter:Connect(function()
        tween(botCard, 0.15, { BackgroundColor3 = Color3.fromRGB(24, 60, 40) })
        tween(bStroke, 0.15, { Thickness = 2.5, Transparency = 0.0 })
    end)
    botCard.MouseLeave:Connect(function()
        tween(botCard, 0.15, { BackgroundColor3 = Color3.fromRGB(16, 40, 28) })
        tween(bStroke, 0.15, { Thickness = 1.8, Transparency = 0.35 })
    end)

    local closeBtn = button(bg, "CloseBtn", "✕",
        UDim2.new(0, 36, 0, 36), UDim2.new(1, -44, 0, 12),
        Color3.fromRGB(180, 40, 40), WHITE)
    closeBtn.ZIndex = 40
    corner(closeBtn, 8)

    closeBtn.Activated:Connect(function()
        sg.Enabled = false
    end)

    rankedBtn.Activated:Connect(function()
        print("[ModeSelectPanel] Ranked Duel Activated (VS Player)")
        sg.Enabled = false
        SignalBus:Fire(Enums.Signal.UIToggle, Enums.Panel.Queue, true, "Ranked")
        task.spawn(function()
            local NetworkManager = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
            NetworkManager.fireServer(Enums.RemoteEvent.JoinQueue, "Ranked")
        end)
    end)

    practiceBtn.Activated:Connect(function()
        print("[ModeSelectPanel] Solo Battle Activated (VS Bot)")
        sg.Enabled = false
        task.spawn(function()
            local NetworkManager = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
            NetworkManager.fireServer(Enums.RemoteEvent.InteractObject, "PracticeEntrance")
        end)
    end)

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
function LobbyGUI.build(force: boolean?)
    if _built and not force then return end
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

    print("[LobbyGUI] All GUI built fresh.")
end

return LobbyGUI

