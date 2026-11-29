--[[
    SocialHUDExtension.lua
    ══════════════════════════════════════════════════════════════════
    Phase 7: Social HUD Extension — Client-Side Module.

    WHAT THIS ADDS TO THE EXISTING HUD:
      • Club Tag Bar  — shows club name + level below the player's stats bar
      • Event Badge   — compact glowing indicator (active event count)
      • Announcement Ticker — scrolling text bar at bottom of screen
      • Spectate Browser button — opens live match list for spectating
      • Social Buttons in ButtonTray — Club, Events, Hall of Fame, Spectate

    DESIGN:
      All elements are additive — they do not modify or replace existing
      LobbyGUI.lua ScreenGui instances. They attach to existing containers
      if found, or create their own ScreenGui as a fallback.

    CONNECTS TO:
      • ClubData RemoteEvent (Server → Client): update club tag
      • EventData RemoteEvent (Server → Client): update event badge count
      • AnnouncementBroadcast RemoteEvent (Server → Client): show ticker
      • ClubUI.show() / EventUI.show() / HallOfFameUI.show() (local modules)

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > SocialHUDExtension
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local Shared    = ReplicatedStorage:WaitForChild("Shared")
local Enums     = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local function getEvent(name: string): RemoteEvent?
    local remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 5)
    if not remotes then return nil end
    local events = remotes:FindFirstChild("Events") or remotes:WaitForChild("Events", 5)
    if not events then return nil end
    return (events:FindFirstChild(name) or events:WaitForChild(name, 5)) :: RemoteEvent?
end

-- ─── Theme ────────────────────────────────────────────────────────────────────
local DARK   = Color3.fromRGB(8,   14,  38)
local NAVY   = Color3.fromRGB(10,  20,  55)
local GOLD   = Color3.fromRGB(255, 215, 0)
local WHITE  = Color3.fromRGB(240, 240, 240)
local TEAL   = Color3.fromRGB(40,  200, 170)
local PURPLE = Color3.fromRGB(140, 80,  255)
local ORANGE = Color3.fromRGB(255, 140, 50)

-- ─── State ────────────────────────────────────────────────────────────────────
local SocialHUDExtension = {}
local _screen: ScreenGui? = nil

-- ─── Helpers ──────────────────────────────────────────────────────────────────
local function tween(obj, t, props)
    TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function corner(p, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = p
end

local function frame(parent, name, size, pos, bg, alpha)
    local f = Instance.new("Frame")
    f.Name = name; f.Size = size; f.Position = pos; f.BackgroundColor3 = bg or NAVY
    f.BackgroundTransparency = alpha or 0; f.BorderSizePixel = 0; f.Parent = parent; return f
end

local function label(parent, name, text, size, pos, color, font, xa)
    local l = Instance.new("TextLabel")
    l.Name = name; l.Size = size; l.Position = pos or UDim2.new(0,0,0,0)
    l.BackgroundTransparency = 1; l.Text = text; l.TextColor3 = color or WHITE
    l.Font = font or Enum.Font.BuilderSansBold
    l.RichText = true
    l.TextScaled = true
    l.TextXAlignment = xa or Enum.TextXAlignment.Center; l.Parent = parent; return l
end

local function iconButton(parent, name, icon, tooltip, size, pos, bg, onClick)
    local btn = Instance.new("TextButton")
    btn.Name = name; btn.Size = size; btn.Position = pos
    btn.BackgroundColor3 = bg
    btn.BackgroundTransparency = 0.15
    btn.Text = icon
    btn.TextColor3 = WHITE
    btn.Font = Enum.Font.BuilderSansBold
    btn.RichText = true
    btn.TextScaled = true
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Parent = parent
    corner(btn, 10)

    local btnStroke = Instance.new("UIStroke")
    btnStroke.Color = Color3.fromRGB(100, 180, 255)
    btnStroke.Thickness = 1.5
    btnStroke.Transparency = 0.4
    btnStroke.Parent = btn

    -- Modern Hover Micro-Animations
    btn.MouseEnter:Connect(function()
        tween(btn, 0.15, {
            BackgroundTransparency = 0.05,
            Size = size + UDim2.new(0, 4, 0, 4),
            Position = pos - UDim2.new(0, 2, 0, 2)
        })
        tween(btnStroke, 0.15, {
            Transparency = 0.0,
            Thickness = 2.0
        })
    end)
    btn.MouseLeave:Connect(function()
        tween(btn, 0.15, {
            BackgroundTransparency = 0.15,
            Size = size,
            Position = pos
        })
        tween(btnStroke, 0.15, {
            Transparency = 0.4,
            Thickness = 1.5
        })
    end)

    if onClick then
        btn.Activated:Connect(function()
            print("[SocialHUD] Button Activated: " .. tooltip)
            -- Click punch
            tween(btn, 0.08, { Size = size - UDim2.new(0, 4, 0, 4) })
            task.delay(0.08, function()
                if btn and btn.Parent then
                    tween(btn, 0.1, { Size = size })
                end
            end)
            onClick()
        end)
    end
    return btn
end

-- ─── Club Tag Bar ──────────────────────────────────────────────────────────────
local function buildClubTagBar(screen: ScreenGui, callbacks: table?)
    local bar = Instance.new("TextButton")
    bar.Name = "ClubTagBar"
    bar.Size = UDim2.new(0, 185, 0, 24)
    bar.Position = UDim2.new(0, 12, 0, 56)
    bar.BackgroundColor3 = Color3.fromRGB(12, 18, 38)
    bar.BackgroundTransparency = 0.2
    bar.BorderSizePixel = 0
    bar.Text = ""
    bar.AutoButtonColor = false
    bar.ZIndex = 5
    bar.Parent = screen
    corner(bar, 6)

    local uistroke = Instance.new("UIStroke")
    uistroke.Thickness = 1
    uistroke.Color = Color3.fromRGB(60, 80, 150)
    uistroke.Transparency = 0.4
    uistroke.Parent = bar

    local badgeLbl = label(bar, "Badge", "🏏",
        UDim2.new(0,24,1,0), UDim2.new(0,6,0,0), GOLD, Enum.Font.GothamBold)
    badgeLbl.ZIndex = 6; badgeLbl.TextScaled = false; badgeLbl.TextSize = 14

    local nameLbl = label(bar, "ClubName", "No Club",
        UDim2.new(1,-80,1,0), UDim2.new(0,30,0,0), WHITE, Enum.Font.Gotham, Enum.TextXAlignment.Left)
    nameLbl.ZIndex = 6; nameLbl.TextScaled = false; nameLbl.TextSize = 12

    local levelLbl = label(bar, "Level", "Lv.1",
        UDim2.new(0,40,1,0), UDim2.new(1,-44,0,0), GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
    levelLbl.ZIndex = 6; levelLbl.TextScaled = false; levelLbl.TextSize = 11

    bar.MouseEnter:Connect(function()
        tween(bar, 0.12, { BackgroundTransparency = 0.05, BackgroundColor3 = Color3.fromRGB(20, 35, 75) })
    end)
    bar.MouseLeave:Connect(function()
        tween(bar, 0.12, { BackgroundTransparency = 0.15, BackgroundColor3 = Color3.fromRGB(12, 22, 50) })
    end)

    if callbacks and callbacks.club then
        bar.Activated:Connect(callbacks.club)
    end

    -- Update from club data
    task.spawn(function()
        local clubRE = getEvent(Enums.RemoteEvent.ClubData or "ClubData")
        if clubRE then
            clubRE.OnClientEvent:Connect(function(data)
                if data and data.ClubName then
                    nameLbl.Text  = (data.Badge or "🏏") .. "  " .. data.ClubName
                    levelLbl.Text = "Lv." .. tostring(data.Level or 1)
                    badgeLbl.Text = data.Badge or "🏏"
                    tween(bar, 0.15, { BackgroundTransparency = 0.1 })
                else
                    nameLbl.Text  = "No Club"
                    levelLbl.Text = ""
                    badgeLbl.Text = "🏏"
                end
            end)
        end
    end)

    return bar
end

-- ─── Announcement Ticker ────────────────────────────────────────────────────────
local function buildAnnouncementTicker(screen: ScreenGui)
    local tickerBg = frame(screen, "AnnouncementTicker",
        UDim2.new(0, 320, 0, 22), UDim2.new(0.5, -160, 0, 48),
        Color3.fromRGB(10, 14, 28), 0.25)
    tickerBg.ZIndex = 5
    corner(tickerBg, 11)
    local uistroke = Instance.new("UIStroke")
    uistroke.Thickness = 1; uistroke.Color = Color3.fromRGB(50,80,140)
    uistroke.Transparency = 0.5; uistroke.Parent = tickerBg

    local megaphone = label(tickerBg, "Icon", "📢",
        UDim2.new(0,24,1,0), UDim2.new(0,6,0,0), ORANGE, Enum.Font.GothamBold)
    megaphone.ZIndex = 6; megaphone.TextScaled = false; megaphone.TextSize = 14

    local msgLbl = label(tickerBg, "Message", "Welcome to Hand Cricket Arena!",
        UDim2.new(1,-40,1,0), UDim2.new(0,32,0,0), WHITE, Enum.Font.Gotham, Enum.TextXAlignment.Left)
    msgLbl.ZIndex = 6; msgLbl.TextScaled = false; msgLbl.TextSize = 12

    local _queue: { string } = {}
    local _showing = false

    local function showNext()
        if _showing or #_queue == 0 then return end
        _showing = true
        local msg = table.remove(_queue, 1)
        msgLbl.Text = msg
        tickerBg.BackgroundTransparency = 0.05

        task.delay(6, function()
            tween(tickerBg, 0.5, { BackgroundTransparency = 0.15 })
            _showing = false
            task.wait(0.6)
            showNext()
        end)
    end

    task.spawn(function()
        local annRE = getEvent(Enums.RemoteEvent.AnnouncementBroadcast or "AnnouncementBroadcast")
        if annRE then
            annRE.OnClientEvent:Connect(function(data: table)
                if not data or not data.Text then return end
                table.insert(_queue, (data.Icon or "📢") .. "  " .. data.Text)
                showNext()
            end)
        end
    end)

    return tickerBg
end

-- ─── Clean Modern Left-Side Quick Dock ──────────────────────────────────────────
local function buildSocialButtons(screen: ScreenGui, callbacks: table)
    local strip = frame(screen, "SocialStrip",
        UDim2.new(0, 48, 0, 110), UDim2.new(0, 14, 0, 138),
        Color3.new(), 1)
    strip.ZIndex = 5

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.Padding = UDim.new(0, 8)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.Parent = strip

    local buttons = {
        { icon = "🏏", tooltip = "My Club",       bg = Color3.fromRGB(15, 38, 95),  fn = callbacks.club     },
        { icon = "👁️", tooltip = "Spectate",       bg = Color3.fromRGB(12, 50, 42),  fn = callbacks.spectate  },
    }

    for _, data in ipairs(buttons) do
        iconButton(strip, data.tooltip, data.icon, data.tooltip,
            UDim2.new(0, 44, 0, 44), UDim2.new(0, 0, 0, 0),
            data.bg, data.fn)
    end

    return strip
end

-- ─── Spectate Browser ──────────────────────────────────────────────────────────
local function buildSpectateBrowser(parentScreen: ScreenGui)
    local screen = Instance.new("ScreenGui")
    screen.Name = "SpectateScreen"
    screen.ResetOnSpawn = false
    screen.DisplayOrder = 50
    screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screen.IgnoreGuiInset = true
    screen.Parent = PlayerGui

    local overlay = frame(screen, "SpectateBrowser",
        UDim2.new(1,0,1,0), UDim2.new(0,0,0,0), Color3.fromRGB(0,0,0), 0.6)
    overlay.ZIndex = 50; overlay.Visible = false

    local panel = frame(overlay, "Panel",
        UDim2.new(0,480,0,420), UDim2.new(0.5,-240,0.5,-210), DARK, 0)
    panel.ZIndex = 51; corner(panel, 14)
    local uistroke = Instance.new("UIStroke")
    uistroke.Thickness = 2; uistroke.Color = TEAL; uistroke.Parent = panel

    local header = frame(panel, "Header", UDim2.new(1,0,0,50), UDim2.new(0,0,0,0),
        Color3.fromRGB(8, 40, 50), 0)
    header.ZIndex = 52; corner(header, 12)
    label(header, "Title", "👁️  SPECTATE A LIVE MATCH",
        UDim2.new(1,-60,1,0), UDim2.new(0,14,0,0), TEAL, Enum.Font.BuilderSansExtraBold, Enum.TextXAlignment.Left).ZIndex = 53

    local closeBtn = Instance.new("TextButton")
    closeBtn.Text = "✕"; closeBtn.Size = UDim2.new(0,34,0,34); closeBtn.Position = UDim2.new(1,-42,0,8)
    closeBtn.BackgroundColor3 = Color3.fromRGB(180,40,40); closeBtn.TextColor3 = WHITE
    closeBtn.Font = Enum.Font.BuilderSansBold; closeBtn.RichText = true; closeBtn.TextScaled = false
    closeBtn.TextSize = 18
    closeBtn.BorderSizePixel = 0; closeBtn.ZIndex = 53; closeBtn.Parent = header; corner(closeBtn, 8)

    local function showSpectate()
        overlay.Visible = true
        overlay.BackgroundTransparency = 1
        tween(overlay, 0.25, { BackgroundTransparency = 0.6 })
        panel.Size = UDim2.new(0, 420, 0, 370)
        panel.Position = UDim2.new(0.5, -210, 0.5, -185)
        panel.BackgroundTransparency = 0
        tween(panel, 0.35, {
            Size = UDim2.new(0, 480, 0, 420),
            Position = UDim2.new(0.5, -240, 0.5, -210),
        })
    end

    local function hideSpectate()
        tween(overlay, 0.2, { BackgroundTransparency = 1 })
        tween(panel, 0.2, {
            Size = UDim2.new(0, 420, 0, 370),
            Position = UDim2.new(0.5, -210, 0.5, -185),
            BackgroundTransparency = 0.8,
        })
        task.delay(0.2, function()
            overlay.Visible = false
        end)
    end

    closeBtn.Activated:Connect(hideSpectate)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1,-16,1,-60); scroll.Position = UDim2.new(0,8,0,54)
    scroll.BackgroundTransparency = 1; scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4; scroll.ScrollBarImageColor3 = TEAL
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; scroll.CanvasSize = UDim2.new(0,0,0,0)
    scroll.ZIndex = 52; scroll.Parent = panel
    local scrollLayout = Instance.new("UIListLayout"); scrollLayout.Padding = UDim.new(0,6); scrollLayout.Parent = scroll

    local noMatchLbl = label(scroll, "NoMatch", "No live matches right now.\nStart a match to appear here!",
        UDim2.new(1,-20,0,60), UDim2.new(0,10,0,10),
        Color3.fromRGB(150,160,195), Enum.Font.Gotham, Enum.TextXAlignment.Center)
    noMatchLbl.TextScaled = false; noMatchLbl.TextSize = 14; noMatchLbl.ZIndex = 53

    -- Track live matches
    local _liveMatches: { [string]: table } = {}

    local function rebuildMatchList()
        for _, c in ipairs(scroll:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        local hasMatches = next(_liveMatches) ~= nil
        noMatchLbl.Visible = not hasMatches
        for matchId, feed in pairs(_liveMatches) do
            local row = frame(scroll, "Match_"..matchId,
                UDim2.new(1,-8,0,56), UDim2.new(0,4,0,0),
                Color3.fromRGB(14, 24, 65), 0)
            row.ZIndex = 53; corner(row, 10)

            local typeIcon = feed.QueueType == "Ranked" and "🏆" or
                             feed.QueueType == "Team2v2" and "🔥" or
                             feed.QueueType == "Team3v3" and "⚡" or "📺"
            label(row, "Mode", typeIcon .. " " .. (feed.QueueType or ""),
                UDim2.new(0,70,0,20), UDim2.new(0,8,0,4),
                GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Left).ZIndex = 54
            label(row, "Players",
                (feed.Player1Name or "P1") .. " vs " .. (feed.Player2Name or "P2"),
                UDim2.new(1,-160,0,20), UDim2.new(0,80,0,4),
                WHITE, Enum.Font.Gotham, Enum.TextXAlignment.Left).ZIndex = 54
            label(row, "Score",
                ("%d – %d  |  %s"):format(feed.Score1 or 0, feed.Score2 or 0, feed.Overs or ""),
                UDim2.new(1,-160,0,18), UDim2.new(0,80,0,26),
                Color3.fromRGB(160,175,220), Enum.Font.Gotham, Enum.TextXAlignment.Left).ZIndex = 54

            local spectBtn = Instance.new("TextButton")
            spectBtn.Text = "👁️ Watch"; spectBtn.Size = UDim2.new(0,90,0,38)
            spectBtn.Position = UDim2.new(1,-98,0,9)
            spectBtn.BackgroundColor3 = TEAL; spectBtn.TextColor3 = DARK
            spectBtn.Font = Enum.Font.GothamBold; spectBtn.TextScaled = true
            spectBtn.BorderSizePixel = 0; spectBtn.ZIndex = 54; spectBtn.Parent = row; corner(spectBtn, 8)
            local capturedMatchId = matchId
            local capturedMode = feed.QueueType == "Ranked" and "RANKED_1V1" or
                                 feed.QueueType == "Team2v2" and "TEAM_2V2" or
                                 feed.QueueType == "Team3v3" and "TEAM_3V3" or nil
            spectBtn.Activated:Connect(function()
                local re = getEvent(Enums.RemoteEvent.SpectateAction or "SpectateAction")
                if re then
                    re:FireServer({ Action = "Join", MatchId = capturedMatchId, Mode = capturedMode })
                end
                hideSpectate()
            end)
        end
    end

    task.spawn(function()
        local matchFeedRE = getEvent(Enums.RemoteEvent.MatchFeedUpdate or "MatchFeedUpdate")
        if matchFeedRE then
            matchFeedRE.OnClientEvent:Connect(function(feed: table)
                if not feed or not feed.MatchId then return end
                if feed.IsLive == false or feed.Status == "Ended" then
                    _liveMatches[feed.MatchId] = nil
                else
                    _liveMatches[feed.MatchId] = feed
                end
                rebuildMatchList()
            end)
        end
    end)

    return overlay, showSpectate, hideSpectate
end

-- ─── Spectator Camera HUD ─────────────────────────────────────────────────────
local function buildSpectatorCycleHUD(screen: ScreenGui)
    local hudBar = frame(screen, "SpectatorCycleHUD",
        UDim2.new(0,360,0,50), UDim2.new(0.5,-180,1,-70),
        Color3.fromRGB(10, 20, 50), 0.15)
    hudBar.ZIndex = 30; corner(hudBar, 12); hudBar.Visible = false

    local prevBtn = Instance.new("TextButton")
    prevBtn.Text = "◄"; prevBtn.Size = UDim2.new(0,50,1,-10)
    prevBtn.Position = UDim2.new(0,5,0,5)
    prevBtn.BackgroundColor3 = Color3.fromRGB(20, 40, 110); prevBtn.TextColor3 = WHITE
    prevBtn.Font = Enum.Font.GothamBold; prevBtn.TextScaled = true; prevBtn.BorderSizePixel = 0
    prevBtn.ZIndex = 31; prevBtn.Parent = hudBar; corner(prevBtn, 8)
    prevBtn.Activated:Connect(function()
        local re = getEvent(Enums.RemoteEvent.SpectatorCycleRequest or "SpectatorCycleRequest")
        if re then re:FireServer({ Direction = -1 }) end
    end)

    local modeLbl = label(hudBar, "ModeLabel", "👁️ Free Cam",
        UDim2.new(1,-120,1,-10), UDim2.new(0,60,0,5),
        TEAL, Enum.Font.GothamBold)
    modeLbl.ZIndex = 31

    local targetLbl = label(hudBar, "Target", "Spectating: Player",
        UDim2.new(1,-120,1,-10), UDim2.new(0,58,0,5), WHITE, Enum.Font.Gotham, Enum.TextXAlignment.Center)
    targetLbl.ZIndex = 31; targetLbl.TextScaled = false; targetLbl.TextSize = 13

    local nextBtn = Instance.new("TextButton")
    nextBtn.Text = "►"; nextBtn.Size = UDim2.new(0,50,1,-10)
    nextBtn.Position = UDim2.new(1,-55,0,5)
    nextBtn.BackgroundColor3 = Color3.fromRGB(20, 40, 110); nextBtn.TextColor3 = WHITE
    nextBtn.Font = Enum.Font.GothamBold; nextBtn.TextScaled = true; nextBtn.BorderSizePixel = 0
    nextBtn.ZIndex = 31; nextBtn.Parent = hudBar; corner(nextBtn, 8)
    nextBtn.Activated:Connect(function()
        local re = getEvent(Enums.RemoteEvent.SpectatorCycleRequest or "SpectatorCycleRequest")
        if re then re:FireServer({ Direction = 1 }) end
    end)

    local leaveBtn = Instance.new("TextButton")
    leaveBtn.Text = "Stop Watching ✕"; leaveBtn.Size = UDim2.new(0,140,0,32)
    leaveBtn.Position = UDim2.new(0.5,-70,-0.8,0)
    leaveBtn.BackgroundColor3 = Color3.fromRGB(180, 40, 40); leaveBtn.TextColor3 = WHITE
    leaveBtn.Font = Enum.Font.GothamBold; leaveBtn.TextScaled = true; leaveBtn.BorderSizePixel = 0
    leaveBtn.ZIndex = 31; leaveBtn.Parent = hudBar; corner(leaveBtn, 8)
    leaveBtn.Activated:Connect(function()
        local re = getEvent(Enums.RemoteEvent.SpectateAction or "SpectateAction")
        if re then re:FireServer({ Action = "Leave" }) end
        hudBar.Visible = false
    end)

    -- Show/hide based on SpectatorTargetSync
    task.spawn(function()
        local syncRE = getEvent(Enums.RemoteEvent.SpectatorTargetSync or "SpectatorTargetSync")
        if syncRE then
            syncRE.OnClientEvent:Connect(function(data: table)
                if data then
                    hudBar.Visible = true
                    targetLbl.Text = ("👁️ %s  [%d / %d]"):format(
                        data.TargetName or "Player",
                        data.TargetIndex or 1,
                        data.TotalTargets or 1)
                else
                    hudBar.Visible = false
                end
            end)
        end
    end)

    return hudBar
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function SocialHUDExtension.build(callbacks: table?)
    callbacks = callbacks or {}

    local screen = Instance.new("ScreenGui")
    screen.Name = "SocialHUD"; screen.ResetOnSpawn = false
    screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screen.Enabled = false -- Hidden during camera intro; enabled on CameraIntroComplete
    screen.Parent = PlayerGui
    _screen = screen

    local clubTagBar                                  = buildClubTagBar(screen, callbacks)
    local ticker                                      = buildAnnouncementTicker(screen)
    local spectateBrowser, showSpectate, hideSpectate = buildSpectateBrowser(screen)
    local cycleHUD                                    = buildSpectatorCycleHUD(screen)
    local socialButtons                               = buildSocialButtons(screen, {
        club      = callbacks.club,
        spectate  = function()
            if spectateBrowser.Visible then
                hideSpectate()
            else
                showSpectate()
            end
        end,
    })

    return {
        ClubTagBar         = clubTagBar,
        AnnouncementTicker = ticker,
        SpectateBrowser    = spectateBrowser,
        SpectatorCycleHUD  = cycleHUD,
        SocialButtons      = socialButtons,
    }
end

return SocialHUDExtension
