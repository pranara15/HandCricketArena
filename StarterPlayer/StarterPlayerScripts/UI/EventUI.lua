--[[
    EventUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 7: Event System UI — Client-Side Module.

    CREATES:
      • EventPanel — Active event browser with objectives, progress bars,
        reward milestones, timers, and event leaderboard
      • EventBadge — Compact HUD indicator showing active event count

    CONNECTS TO:
      • EventData RemoteEvent (Server → Client: event state push)
      • GetEventData RemoteFunction (initial fetch on load)

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > EventUI
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local function getEvent(name: string): RemoteEvent?
    local remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 5)
    if not remotes then return nil end
    local events = remotes:FindFirstChild("Events") or remotes:WaitForChild("Events", 5)
    if not events then return nil end
    return (events:FindFirstChild(name) or events:WaitForChild(name, 5)) :: RemoteEvent?
end

local function getFunction(name: string): RemoteFunction?
    local remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 5)
    if not remotes then return nil end
    local functions = remotes:FindFirstChild("Functions") or remotes:WaitForChild("Functions", 5)
    if not functions then return nil end
    return (functions:FindFirstChild(name) or functions:WaitForChild(name, 5)) :: RemoteFunction?
end

-- ─── Theme ────────────────────────────────────────────────────────────────────
local NAVY   = Color3.fromRGB(10,  20,  55)
local DARK   = Color3.fromRGB(8,   14,  38)
local GOLD   = Color3.fromRGB(255, 215, 0)
local WHITE  = Color3.fromRGB(240, 240, 240)
local GREEN  = Color3.fromRGB(52,  200, 90)
local TEAL   = Color3.fromRGB(40,  200, 170)

local EventUI = {}
local _screenGui: ScreenGui? = nil
local _currentEvents: table = {}

-- ─── Helpers ──────────────────────────────────────────────────────────────────
local function tween(obj, t, props)
    TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function corner(p, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = p
end

local function stroke(p, t, c)
    local s = Instance.new("UIStroke"); s.Thickness = t or 1.5; s.Color = c or GOLD; s.Parent = p
end

local function frame(parent, name, size, pos, bg, alpha)
    local f = Instance.new("Frame")
    f.Name = name; f.Size = size; f.Position = pos; f.BackgroundColor3 = bg or NAVY
    f.BackgroundTransparency = alpha or 0; f.BorderSizePixel = 0; f.Parent = parent; return f
end

local function label(parent, name, text, size, pos, color, font, xa)
    local l = Instance.new("TextLabel")
    l.Name = name; l.Size = size; l.Position = pos or UDim2.new(0,0,0,0)
    l.BackgroundTransparency = 1; l.Text = text
    l.TextColor3 = color or WHITE; l.Font = font or Enum.Font.GothamBold
    l.TextScaled = true; l.TextXAlignment = xa or Enum.TextXAlignment.Left; l.Parent = parent; return l
end

local function formatTime(seconds: number): string
    if seconds <= 0 then return "Ended" end
    local days  = math.floor(seconds / 86400)
    local hours = math.floor((seconds % 86400) / 3600)
    local mins  = math.floor((seconds % 3600) / 60)
    if days > 0 then return ("%dd %dh"):format(days, hours)
    elseif hours > 0 then return ("%dh %dm"):format(hours, mins)
    else return ("%dm"):format(mins) end
end

-- ─── Build single event card ──────────────────────────────────────────────────
local function buildEventCard(parent: ScrollingFrame, evt: table)
    local progress = evt.Progress or 0
    local target   = evt.Target or 1
    local pct      = math.clamp(progress / math.max(target, 1), 0, 1)
    local isDone   = progress >= target

    local card = frame(parent, "Card_"..evt.EventId,
        UDim2.new(1,-12,0,170), UDim2.new(0,6,0,0),
        Color3.fromRGB(14, 24, 65), 0)
    corner(card, 12)
    stroke(card, isDone and 2 or 1.5, isDone and GOLD or Color3.fromRGB(60,80,150))

    -- Header row
    local iconLbl = label(card, "Icon", evt.Icon or "🎯",
        UDim2.new(0,32,0,32), UDim2.new(0,12,0,10), GOLD, Enum.Font.GothamBold)
    iconLbl.TextScaled = false; iconLbl.TextSize = 22

    local nameLbl = label(card, "Name", evt.Name or "Event",
        UDim2.new(1,-80,0,24), UDim2.new(0,50,0,10), WHITE, Enum.Font.GothamBold)
    nameLbl.TextScaled = false; nameLbl.TextSize = 15

    -- Timer
    local timeRemaining = evt.EndTime and math.max(evt.EndTime - os.time(), 0) or 0
    local timerLbl = label(card, "Timer", "⏳ " .. formatTime(timeRemaining),
        UDim2.new(1,-80,0,18), UDim2.new(0,50,0,34),
        Color3.fromRGB(160, 170, 220), Enum.Font.Gotham)
    timerLbl.TextScaled = false; timerLbl.TextSize = 12

    -- Progress bar
    local track = frame(card, "Track",
        UDim2.new(1,-24,0,10), UDim2.new(0,12,0,62),
        Color3.fromRGB(20, 30, 80), 0)
    corner(track, 5)
    local fill = frame(track, "Fill",
        UDim2.new(pct, 0, 1, 0), UDim2.new(0,0,0,0),
        isDone and GOLD or TEAL, 0)
    corner(fill, 5)

    local progLbl = label(card, "Progress",
        ("%d / %d %s  (%.0f%%)"):format(progress, target, evt.Type or "", pct * 100),
        UDim2.new(1,-24,0,16), UDim2.new(0,12,0,74),
        Color3.fromRGB(170, 185, 230), Enum.Font.Gotham)
    progLbl.TextScaled = false; progLbl.TextSize = 12

    -- Rewards row
    local claimed = evt.ClaimedMilestones or {}
    local rewardY = 94
    label(card, "RewardTitle", "REWARDS:",
        UDim2.new(1,-24,0,16), UDim2.new(0,12,0,rewardY),
        GOLD, Enum.Font.GothamBold).TextScaled = false
    local rLbl = Instance.new("TextLabel"); rLbl.Name = "RewardTitle"
    rewardY += 18

    local rewardText = ""
    for _, r in ipairs(evt.Rewards or {}) do
        local ms = tostring(r.Milestone)
        local done = claimed[r.Milestone] == true
        local reward = r.Type == "Coins" and ("🪙 " .. tostring(r.Amount)) or
                       r.Type == "XP"    and ("⭐ " .. tostring(r.Amount) .. " XP") or
                       (r.Id or "Item")
        local marker = done and "✅" or (progress >= r.Milestone and "🎁" or "○")
        rewardText = rewardText .. marker .. " At " .. ms .. ": " .. reward .. "   "
    end

    local rwLabel = label(card, "Rewards", rewardText,
        UDim2.new(1,-24,0,22), UDim2.new(0,12,0,rewardY),
        Color3.fromRGB(160, 200, 255), Enum.Font.Gotham)
    rwLabel.TextScaled = false; rwLabel.TextSize = 11; rwLabel.TextTruncate = Enum.TextTruncate.AtEnd

    -- Leaderboard top 3
    if evt.Leaderboard and #evt.Leaderboard > 0 then
        local lbY = rewardY + 26
        label(card, "LBTitle", "🏆 TOP:",
            UDim2.new(0,60,0,16), UDim2.new(0,12,0,lbY),
            GOLD, Enum.Font.GothamBold).TextScaled = false

        local lbText = ""
        for i = 1, math.min(3, #evt.Leaderboard) do
            local e = evt.Leaderboard[i]
            lbText = lbText .. ("#%d %s (%s)  "):format(i, e.Name or "?", tostring(e.Score or 0))
        end
        local lbLabel = label(card, "LBEntries", lbText,
            UDim2.new(1,-90,0,16), UDim2.new(0,70,0,lbY),
            Color3.fromRGB(200, 215, 255), Enum.Font.Gotham)
        lbLabel.TextScaled = false; lbLabel.TextSize = 11; lbLabel.TextTruncate = Enum.TextTruncate.AtEnd
    end

    -- Completed badge
    if isDone then
        local badge = frame(card, "DoneBadge",
            UDim2.new(0,90,0,28), UDim2.new(1,-100,0,10),
            GOLD, 0)
        corner(badge, 8)
        label(badge, "Text", "✅ COMPLETE",
            UDim2.new(1,0,1,0), UDim2.new(0,0,0,0), DARK, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    end
end

-- ─── Build main event panel ───────────────────────────────────────────────────
local function buildEventPanel(screen: ScreenGui)
    local overlay = frame(screen, "EventOverlay",
        UDim2.new(1,0,1,0), UDim2.new(0,0,0,0), Color3.fromRGB(0,0,0), 0.55)
    overlay.ZIndex = 40; overlay.Visible = false

    local panel = frame(overlay, "EventPanel",
        UDim2.new(0,540,0,540), UDim2.new(0.5,-270,0.5,-270), DARK, 0)
    panel.ZIndex = 41; corner(panel, 16); stroke(panel, 2, TEAL)

    -- Header
    local header = frame(panel, "Header", UDim2.new(1,0,0,56), UDim2.new(0,0,0,0),
        Color3.fromRGB(8, 40, 60), 0)
    header.ZIndex = 42; corner(header, 14)
    local grad = Instance.new("UIGradient"); grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 60, 80)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 25, 45)),
    }); grad.Rotation = 90; grad.Parent = header

    label(header, "Title", "🎯  ACTIVE EVENTS",
        UDim2.new(1,-60,1,0), UDim2.new(0,16,0,0), TEAL, Enum.Font.GothamBold).ZIndex = 43

    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "Close"; closeBtn.Text = "✕"
    closeBtn.Size = UDim2.new(0,36,0,36); closeBtn.Position = UDim2.new(1,-46,0,10)
    closeBtn.BackgroundColor3 = Color3.fromRGB(180,40,40); closeBtn.TextColor3 = WHITE
    closeBtn.Font = Enum.Font.BuilderSansBold; closeBtn.RichText = true; closeBtn.TextScaled = false
    closeBtn.TextSize = 18
    closeBtn.BorderSizePixel = 0; closeBtn.ZIndex = 43; closeBtn.Parent = header
    corner(closeBtn, 8); closeBtn.Activated:Connect(function() EventUI.hide() end)

    -- No events state
    local noEvt = label(panel, "NoEvents", "No active events right now.\nCheck back soon! 🎯",
        UDim2.new(1,-40,0,80), UDim2.new(0,20,0,80),
        Color3.fromRGB(160,170,200), Enum.Font.Gotham, Enum.TextXAlignment.Center)
    noEvt.ZIndex = 42; noEvt.TextScaled = false; noEvt.TextSize = 15

    -- Scrolling event cards
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "EventScroll"; scroll.Size = UDim2.new(1,-20,1,-70)
    scroll.Position = UDim2.new(0,10,0,62); scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0; scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = TEAL; scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.CanvasSize = UDim2.new(0,0,0,0); scroll.ZIndex = 42; scroll.Parent = panel
    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0,8); listLayout.Parent = scroll

    -- Refresh function
    local function refreshEvents(data: table?)
        _currentEvents = (data and data.Events) or {}
        for _, c in ipairs(scroll:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        noEvt.Visible = #_currentEvents == 0
        for _, evt in ipairs(_currentEvents) do
            buildEventCard(scroll, evt)
        end
    end

    -- Server push
    task.spawn(function()
        local dataRE = getEvent(Enums.RemoteEvent.EventData or "EventData")
        if dataRE then
            dataRE.OnClientEvent:Connect(function(data: table)
                refreshEvents(data)
            end)
        end
    end)

    -- Initial fetch
    task.spawn(function()
        local rf = getFunction(Enums.RemoteFunction.GetEventData or "GetEventData")
        if rf then
            local ok, data = pcall(function() return rf:InvokeServer() end)
            if ok and data then refreshEvents(data) end
        end
    end)

    return overlay, function(data) refreshEvents(data) end
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function EventUI.build()
    local screen = Instance.new("ScreenGui")
    screen.Name = "EventScreen"; screen.ResetOnSpawn = false
    screen.DisplayOrder = 50
    screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; screen.Parent = PlayerGui
    _screenGui = screen

    local overlay, refreshFn = buildEventPanel(screen)
    return overlay, refreshFn
end

function EventUI.show()
    if _screenGui then
        local ov = _screenGui:FindFirstChild("EventOverlay") :: Frame?
        if ov then
            ov.Visible = true
            ov.BackgroundTransparency = 1
            tween(ov, 0.25, { BackgroundTransparency = 0.55 })

            local panel = ov:FindFirstChild("EventPanel") :: Frame?
            if panel then
                panel.Size = UDim2.new(0, 480, 0, 480)
                panel.Position = UDim2.new(0.5, -240, 0.5, -240)
                panel.BackgroundTransparency = 0
                tween(panel, 0.35, {
                    Size = UDim2.new(0, 540, 0, 540),
                    Position = UDim2.new(0.5, -270, 0.5, -270),
                })
            end
        end
    end
end

function EventUI.hide()
    if _screenGui then
        local ov = _screenGui:FindFirstChild("EventOverlay") :: Frame?
        if ov then
            tween(ov, 0.2, { BackgroundTransparency = 1 })
            local panel = ov:FindFirstChild("EventPanel") :: Frame?
            if panel then
                tween(panel, 0.2, {
                    Size = UDim2.new(0, 480, 0, 480),
                    Position = UDim2.new(0.5, -240, 0.5, -240),
                    BackgroundTransparency = 0.8,
                })
            end
            task.delay(0.2, function()
                ov.Visible = false
            end)
        end
    end
end

function EventUI.getActiveCount(): number
    return #_currentEvents
end

return EventUI
