--[[
    ClubUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 7: Club Management UI — Client-Side Module.

    CREATES:
      • ClubPanel — Full club management screen (create, view, manage)
        └─ CreateForm — Name, Badge, Description inputs
        └─ ClubProfile — Club name, badge, level, XP bar, members
        └─ MemberList — Scrollable member list with role actions
        └─ InvitePanel — Search/invite players by username
      • ClubInviteToast — Pop-up when a club invite arrives

    CONNECTS TO:
      • ClubAction RemoteEvent (Client → Server)
      • ClubData RemoteEvent (Server → Client)
      • ClubInvite RemoteEvent (Server → Client, invite toast)
      • GetClubData RemoteFunction (initial fetch)

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > ClubUI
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
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))

-- ─── Remotes ──────────────────────────────────────────────────────────────────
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

local function fireClubAction(payload: table)
    local re = getEvent(Enums.RemoteEvent.ClubAction or "ClubAction")
    if re then
        re:FireServer(payload)
    end
end

-- ─── Theme ────────────────────────────────────────────────────────────────────
local NAVY   = Color3.fromRGB(10,  20,  55)
local DARK   = Color3.fromRGB(8,   14,  38)
local GOLD   = Color3.fromRGB(255, 215, 0)
local WHITE  = Color3.fromRGB(240, 240, 240)
local GREEN  = Color3.fromRGB(52,  200, 90)
local RED    = Color3.fromRGB(220, 60,  60)
local BLUE   = Color3.fromRGB(80,  160, 255)
local PURPLE = Color3.fromRGB(140, 80,  255)

-- ─── State ────────────────────────────────────────────────────────────────────
local ClubUI = {}
local _clubData: table? = nil  -- Current club data pushed from server
local _screenGui: ScreenGui? = nil
local _pendingInvite: table?  = nil
local _refreshUIFunc: ((table?) -> ())? = nil

-- ─── Helpers ──────────────────────────────────────────────────────────────────
local function tween(obj, t, props)
    TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function corner(parent, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = parent; return c
end

local function stroke(parent, t, c)
    local s = Instance.new("UIStroke"); s.Thickness = t or 1.5; s.Color = c or GOLD; s.Parent = parent; return s
end

local function frame(parent, name, size, pos, bg, alpha)
    local f = Instance.new("Frame")
    f.Name = name; f.Size = size; f.Position = pos; f.BackgroundColor3 = bg or NAVY
    f.BackgroundTransparency = alpha or 0; f.BorderSizePixel = 0; f.Parent = parent; return f
end

local function label(parent, name, text, size, pos, color, font, xa, ya)
    local l = Instance.new("TextLabel")
    l.Name = name; l.Size = size; l.Position = pos or UDim2.new(0,0,0,0)
    l.BackgroundTransparency = 1; l.Text = text
    l.TextColor3 = color or WHITE; l.Font = font or Enum.Font.GothamBold
    l.TextScaled = true; l.TextXAlignment = xa or Enum.TextXAlignment.Center
    l.TextYAlignment = ya or Enum.TextYAlignment.Center; l.Parent = parent; return l
end

local function button(parent, name, text, size, pos, bg, textColor, onClick)
    local b = Instance.new("TextButton")
    b.Name = name; b.Size = size; b.Position = pos; b.BackgroundColor3 = bg or GOLD
    b.Text = text; b.TextColor3 = textColor or DARK; b.Font = Enum.Font.GothamBold
    b.TextScaled = true; b.BorderSizePixel = 0; b.Parent = parent
    corner(b, 8)
    if onClick then b.Activated:Connect(onClick) end
    b.MouseEnter:Connect(function() tween(b, 0.12, { BackgroundColor3 = Color3.new(1,1,1) }) end)
    b.MouseLeave:Connect(function() tween(b, 0.12, { BackgroundColor3 = bg or GOLD }) end)
    return b
end

local function textInput(parent, name, placeholder, size, pos)
    local box = Instance.new("TextBox")
    box.Name = name; box.Size = size; box.Position = pos
    box.BackgroundColor3 = Color3.fromRGB(20, 30, 70); box.BackgroundTransparency = 0
    box.TextColor3 = WHITE; box.PlaceholderText = placeholder or ""
    box.PlaceholderColor3 = Color3.fromRGB(130, 140, 180)
    box.Font = Enum.Font.Gotham; box.TextScaled = true; box.TextXAlignment = Enum.TextXAlignment.Left
    box.Text = ""; box.BorderSizePixel = 0; box.Parent = parent
    corner(box, 8); stroke(box, 1.5, Color3.fromRGB(60, 80, 150))
    local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 10); pad.Parent = box
    return box
end

-- ─── XP Bar builder ───────────────────────────────────────────────────────────
local function buildXPBar(parent, xp: number, level: number)
    local levels = GameConfig.CLUBS and GameConfig.CLUBS.LEVELS or {}
    local currentEntry = levels[level] or { XPRequired = 0 }
    local nextEntry    = levels[level + 1]
    local baseXP  = currentEntry.XPRequired or 0
    local nextXP  = nextEntry and nextEntry.XPRequired or (baseXP + 1000)
    local progress = math.clamp((xp - baseXP) / math.max(nextXP - baseXP, 1), 0, 1)

    local track = frame(parent, "XPTrack", UDim2.new(1,-20,0,12), UDim2.new(0,10,0,0), Color3.fromRGB(20,30,70), 0)
    corner(track, 6)
    local fill = frame(track, "XPFill", UDim2.new(progress, 0, 1, 0), UDim2.new(0,0,0,0), GOLD, 0)
    corner(fill, 6)
    local xpLabel = label(parent, "XPLabel",
        ("Level %d  ·  %d / %d XP"):format(level, xp - baseXP, nextXP - baseXP),
        UDim2.new(1,-20,0,16), UDim2.new(0,10,0,14),
        Color3.fromRGB(200, 200, 220), Enum.Font.Gotham, Enum.TextXAlignment.Left)
    xpLabel.TextScaled = false; xpLabel.TextSize = 13
end

-- ─── Build Club Panel ─────────────────────────────────────────────────────────
local function buildClubPanel(screen: ScreenGui)
    -- Background overlay
    local overlay = frame(screen, "ClubOverlay",
        UDim2.new(1,0,1,0), UDim2.new(0,0,0,0),
        Color3.fromRGB(0,0,0), 0.55)
    overlay.ZIndex = 40

    -- Main panel
    local panel = frame(overlay, "ClubPanel",
        UDim2.new(0,580,0,520), UDim2.new(0.5,-290,0.5,-260),
        DARK, 0)
    panel.ZIndex = 41
    corner(panel, 16)
    stroke(panel, 2, GOLD)

    -- Gradient header
    local header = frame(panel, "Header",
        UDim2.new(1,0,0,56), UDim2.new(0,0,0,0),
        Color3.fromRGB(18, 30, 80), 0)
    header.ZIndex = 42
    corner(header, 14)
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 40, 120)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 20, 60)),
    })
    grad.Rotation = 90; grad.Parent = header

    local titleLbl = label(header, "Title", "🏏  MY CLUB",
        UDim2.new(1,-60,1,0), UDim2.new(0,16,0,0),
        GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
    titleLbl.ZIndex = 43

    local closeBtn = button(header, "CloseBtn", "✕",
        UDim2.new(0,36,0,36), UDim2.new(1,-46,0,10),
        Color3.fromRGB(180,40,40), WHITE, function()
            ClubUI.hide()
        end)
    closeBtn.ZIndex = 43

    -- Tab buttons
    local tabRow = frame(panel, "TabRow",
        UDim2.new(1,0,0,40), UDim2.new(0,0,0,58),
        Color3.fromRGB(14, 24, 60), 0)
    tabRow.ZIndex = 42
    local tabLayout = Instance.new("UIListLayout"); tabLayout.FillDirection = Enum.FillDirection.Horizontal
    tabLayout.Padding = UDim.new(0,4); tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center; tabLayout.Parent = tabRow

    local tabs = { "Overview", "Members", "Create" }
    local tabBtns = {}
    for _, tabName in ipairs(tabs) do
        local tb = button(tabRow, "Tab_"..tabName, tabName,
            UDim2.new(0,120,0,32), UDim2.new(0,0,0,4),
            NAVY, WHITE, nil)
        tb.ZIndex = 43
        tabBtns[tabName] = tb
    end

    -- Content area
    local content = frame(panel, "Content",
        UDim2.new(1,-20,0,390), UDim2.new(0,10,0,102),
        Color3.fromRGB(12, 20, 50), 0.3)
    content.ZIndex = 42; corner(content, 10)

    -- ─ Overview Page ─────────────────────────────────────────────
    local overviewPage = frame(content, "OverviewPage", UDim2.new(1,0,1,0), UDim2.new(0,0,0,0), Color3.new(), 1)
    overviewPage.ZIndex = 43

    -- No Club state
    local noClubFrame = frame(overviewPage, "NoClub", UDim2.new(1,0,1,0), UDim2.new(0,0,0,0), Color3.new(), 1)
    noClubFrame.ZIndex = 44
    label(noClubFrame, "Msg", "You are not in a club.\nJoin one to earn Club XP together!",
        UDim2.new(1,-40,0,80), UDim2.new(0,20,0,60),
        Color3.fromRGB(160,170,200), Enum.Font.Gotham, Enum.TextXAlignment.Center).ZIndex = 45

    -- Club Info state
    local clubInfoFrame = frame(overviewPage, "ClubInfo", UDim2.new(1,0,1,0), UDim2.new(0,0,0,0), Color3.new(), 1)
    clubInfoFrame.ZIndex = 44; clubInfoFrame.Visible = false

    local badgeLbl = label(clubInfoFrame, "Badge", "🏏",
        UDim2.new(0,64,0,64), UDim2.new(0.5,-32,0,12), GOLD, Enum.Font.GothamBold)
    badgeLbl.ZIndex = 45

    local nameLbl = label(clubInfoFrame, "ClubName", "Loading...",
        UDim2.new(1,-20,0,32), UDim2.new(0,10,0,82), WHITE, Enum.Font.GothamBold)
    nameLbl.ZIndex = 45

    local descLbl = label(clubInfoFrame, "Desc", "",
        UDim2.new(1,-20,0,22), UDim2.new(0,10,0,116),
        Color3.fromRGB(160,170,210), Enum.Font.Gotham)
    descLbl.ZIndex = 45; descLbl.TextScaled = false; descLbl.TextSize = 13

    local statsLbl = label(clubInfoFrame, "Stats", "",
        UDim2.new(1,-20,0,22), UDim2.new(0,10,0,142),
        Color3.fromRGB(180,200,255), Enum.Font.Gotham)
    statsLbl.ZIndex = 45; statsLbl.TextScaled = false; statsLbl.TextSize = 13

    local xpContainer = frame(clubInfoFrame, "XPContainer",
        UDim2.new(1,-20,0,38), UDim2.new(0,10,0,170), Color3.new(), 1)
    xpContainer.ZIndex = 45

    -- Action buttons row (leave, disband)
    local actRow = frame(clubInfoFrame, "ActionRow",
        UDim2.new(1,-20,0,36), UDim2.new(0,10,1,-44), Color3.new(), 1)
    actRow.ZIndex = 45
    local actLayout = Instance.new("UIListLayout"); actLayout.FillDirection = Enum.FillDirection.Horizontal
    actLayout.Padding = UDim.new(0,8); actLayout.Parent = actRow

    button(actRow, "LeaveBtn", "🚪 Leave Club",
        UDim2.new(0,150,0,34), UDim2.new(0,0,0,1),
        Color3.fromRGB(180,40,40), WHITE, function()
            fireClubAction({ Action = "Leave" })
        end).ZIndex = 46

    -- ─ Members Page ──────────────────────────────────────────────
    local membersPage = frame(content, "MembersPage", UDim2.new(1,0,1,0), UDim2.new(0,0,0,0), Color3.new(), 1)
    membersPage.ZIndex = 43; membersPage.Visible = false

    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "MemberScroll"; scroll.Size = UDim2.new(1,-10,1,-50)
    scroll.Position = UDim2.new(0,5,0,0); scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0; scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = GOLD; scroll.CanvasSize = UDim2.new(0,0,0,0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; scroll.ZIndex = 44; scroll.Parent = membersPage
    local listLayout = Instance.new("UIListLayout"); listLayout.Padding = UDim.new(0,4)
    listLayout.Parent = scroll

    local inviteBox = textInput(membersPage, "InviteUserId", "Player UserId to invite...",
        UDim2.new(1,-100,0,34), UDim2.new(0,5,1,-38))
    button(membersPage, "InviteBtn", "Invite",
        UDim2.new(0,88,0,34), UDim2.new(1,-90,1,-38),
        GREEN, DARK, function()
            local uid = tonumber(inviteBox.Text)
            if uid then
                fireClubAction({ Action = "Invite", TargetUserId = uid })
                inviteBox.Text = ""
            end
        end).ZIndex = 45

    -- ─ Create Page ───────────────────────────────────────────────
    local createPage = frame(content, "CreatePage", UDim2.new(1,0,1,0), UDim2.new(0,0,0,0), Color3.new(), 1)
    createPage.ZIndex = 43; createPage.Visible = false

    label(createPage, "CreateTitle", "Create a New Club",
        UDim2.new(1,-20,0,28), UDim2.new(0,10,0,16),
        GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Left).ZIndex = 44

    local nameBox = textInput(createPage, "NameBox", "Club name (3-24 chars)...",
        UDim2.new(1,-20,0,38), UDim2.new(0,10,0,52))
    local descBox = textInput(createPage, "DescBox", "Club description (optional)...",
        UDim2.new(1,-20,0,38), UDim2.new(0,10,0,96))
    local badgeBox = textInput(createPage, "BadgeBox", "Badge emoji (e.g. 🏏)...",
        UDim2.new(1,-20,0,38), UDim2.new(0,10,0,140))

    button(createPage, "CreateBtn", "✅ Create Club",
        UDim2.new(0,200,0,40), UDim2.new(0.5,-100,0,192),
        GREEN, DARK, function()
            local name = nameBox.Text:match("^%s*(.-)%s*$")
            if #name >= 3 then
                fireClubAction({
                    Action      = "Create",
                    Name        = name,
                    Badge       = badgeBox.Text ~= "" and badgeBox.Text or nil,
                    Description = descBox.Text ~= "" and descBox.Text or nil,
                })
                nameBox.Text = ""; descBox.Text = ""; badgeBox.Text = ""
            end
        end).ZIndex = 44

    -- ─ Tab Switching ──────────────────────────────────────────────
    local pages = { Overview = overviewPage, Members = membersPage, Create = createPage }
    local function switchTab(tabName: string)
        for name, pg in pairs(pages) do
            pg.Visible = (name == tabName)
        end
        for name, tb in pairs(tabBtns) do
            tb.BackgroundColor3 = (name == tabName) and GOLD or NAVY
            tb.TextColor3       = (name == tabName) and DARK or WHITE
        end
    end
    switchTab("Overview")

    for name, tb in pairs(tabBtns) do
        local capName = name
        tb.Activated:Connect(function() switchTab(capName) end)
    end

    -- ─ Data refresh function ──────────────────────────────────────
    local function refreshUI(data: table?)
        _clubData = data
        if not data then
            noClubFrame.Visible  = true
            clubInfoFrame.Visible = false
            return
        end
        noClubFrame.Visible  = false
        clubInfoFrame.Visible = true

        badgeLbl.Text = data.Badge or "🏏"
        nameLbl.Text  = data.ClubName or "Unknown"
        descLbl.Text  = data.Description or ""
        statsLbl.Text = ("Members: %d  ·  Wins: %d  ·  Matches: %d"):format(
            data.MemberCount or 0, data.Wins or 0, data.Matches or 0)

        -- Clear and rebuild XP bar
        for _, c in ipairs(xpContainer:GetChildren()) do c:Destroy() end
        buildXPBar(xpContainer, data.XP or 0, data.Level or 1)

        -- Rebuild member list
        for _, c in ipairs(scroll:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        if data.MemberNames then
            for uidStr, name in pairs(data.MemberNames) do
                local role = (data.Roles and data.Roles[uidStr]) or "Member"
                local row = frame(scroll, "Row_"..uidStr,
                    UDim2.new(1,-8,0,38), UDim2.new(0,4,0,0),
                    Color3.fromRGB(18, 28, 65), 0)
                row.ZIndex = 45; corner(row, 6)

                local roleIcon = (role == Enums.ClubRole.Owner) and "👑" or
                                 (role == Enums.ClubRole.Admin)  and "⭐" or "·"
                label(row, "Name", roleIcon .. "  " .. name,
                    UDim2.new(1,-100,1,0), UDim2.new(0,10,0,0),
                    WHITE, Enum.Font.Gotham, Enum.TextXAlignment.Left).ZIndex = 46

                label(row, "Role", role,
                    UDim2.new(0,80,1,0), UDim2.new(1,-90,0,0),
                    Color3.fromRGB(150,160,200), Enum.Font.Gotham, Enum.TextXAlignment.Right).ZIndex = 46
            end
        end
    end

    -- ─ Server push ────────────────────────────────────────────────
    task.spawn(function()
        local dataRE = getEvent(Enums.RemoteEvent.ClubData or "ClubData")
        if dataRE then
            dataRE.OnClientEvent:Connect(function(data: table?)
                refreshUI(data)
            end)
        end
    end)

    -- Initial fetch
    task.spawn(function()
        local rf = getFunction(Enums.RemoteFunction.GetClubData or "GetClubData")
        if rf then
            local ok, data = pcall(function() return rf:InvokeServer() end)
            if ok and data then refreshUI(data) end
        end
    end)

    overlay.Visible = false
    _refreshUIFunc = refreshUI
    return overlay, refreshUI
end

-- ─── Club Invite Toast ────────────────────────────────────────────────────────
local function buildInviteToast(screen: ScreenGui)
    local toast = frame(screen, "ClubInviteToast",
        UDim2.new(0,340,0,90), UDim2.new(0.5,-170,1,-110),
        Color3.fromRGB(14, 24, 60), 0)
    toast.ZIndex = 60; corner(toast, 12); stroke(toast, 2, BLUE)
    toast.Visible = false

    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(15, 30, 90)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 20, 55)),
    }); grad.Rotation = 90; grad.Parent = toast

    label(toast, "Icon", "📨",
        UDim2.new(0,40,0,40), UDim2.new(0,12,0,12), WHITE, Enum.Font.GothamBold).ZIndex = 61

    local msg = label(toast, "Msg", "Club Invite",
        UDim2.new(1,-120,0,40), UDim2.new(0,58,0,8),
        WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
    msg.ZIndex = 61; msg.TextScaled = false; msg.TextSize = 14

    local sub = label(toast, "Sub", "from Someone",
        UDim2.new(1,-120,0,20), UDim2.new(0,58,0,28),
        Color3.fromRGB(160,175,220), Enum.Font.Gotham, Enum.TextXAlignment.Left)
    sub.ZIndex = 61; sub.TextScaled = false; sub.TextSize = 12

    button(toast, "AcceptBtn", "✓",
        UDim2.new(0,44,0,34), UDim2.new(1,-102,0.5,-17),
        GREEN, WHITE, function()
            fireClubAction({ Action = "AcceptInvite" })
            toast.Visible = false; _pendingInvite = nil
        end).ZIndex = 62

    button(toast, "RejectBtn", "✕",
        UDim2.new(0,44,0,34), UDim2.new(1,-52,0.5,-17),
        RED, WHITE, function()
            fireClubAction({ Action = "RejectInvite" })
            toast.Visible = false; _pendingInvite = nil
        end).ZIndex = 62

    task.spawn(function()
        local inviteRE = getEvent(Enums.RemoteEvent.ClubInvite or "ClubInvite")
        if inviteRE then
            inviteRE.OnClientEvent:Connect(function(data: table)
                if not data then return end
                _pendingInvite = data
                msg.Text = (data.ClubBadge or "🏏") .. "  " .. (data.ClubName or "Unknown")
                sub.Text = "Invited by " .. (data.FromName or "Someone")
                toast.Visible = true

                -- Auto-expire after 30s
                task.delay(30, function()
                    if toast.Visible then
                        toast.Visible = false
                        _pendingInvite = nil
                    end
                end)
            end)
        end
    end)

    return toast
end

-- ─── Build & Export ───────────────────────────────────────────────────────────

function ClubUI.build(): (Frame, (table?) -> ())
    if _screenGui and _screenGui.Parent then
        local overlay = _screenGui:FindFirstChild("ClubOverlay") :: Frame?
        return overlay or Instance.new("Frame"), function() end
    end

    local screen = Instance.new("ScreenGui")
    screen.Name = "ClubScreen"
    screen.ResetOnSpawn = false
    screen.DisplayOrder = 35
    screen.Enabled = true
    screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screen.Parent = PlayerGui
    _screenGui = screen

    local overlay, refreshUI = buildClubPanel(screen)
    buildInviteToast(screen)

    return overlay, refreshUI
end

--- Show the club panel
function ClubUI.show()
    if not _screenGui or not _screenGui.Parent then
        ClubUI.build()
    end
    if _screenGui then
        _screenGui.Enabled = true
        local overlay = _screenGui:FindFirstChild("ClubOverlay") :: Frame?
        if overlay then
            overlay.Visible = true
            overlay.BackgroundTransparency = 1
            tween(overlay, 0.25, { BackgroundTransparency = 0.55 })

            local panel = overlay:FindFirstChild("ClubPanel") :: Frame?
            if panel then
                panel.Size = UDim2.new(0, 520, 0, 460)
                panel.Position = UDim2.new(0.5, -260, 0.5, -230)
                panel.BackgroundTransparency = 0
                tween(panel, 0.35, {
                    Size = UDim2.new(0, 580, 0, 520),
                    Position = UDim2.new(0.5, -290, 0.5, -260),
                })
            end
        end

        -- Refresh club data from server
        task.spawn(function()
            local rf = getFunction(Enums.RemoteFunction.GetClubData or "GetClubData")
            if rf then
                local ok, data = pcall(function() return rf:InvokeServer() end)
                if ok and data and _refreshUIFunc then
                    _refreshUIFunc(data)
                end
            end
        end)
    end
end

--- Hide the club panel
function ClubUI.hide()
    if _screenGui then
        local overlay = _screenGui:FindFirstChild("ClubOverlay") :: Frame?
        if overlay then
            tween(overlay, 0.2, { BackgroundTransparency = 1 })
            local panel = overlay:FindFirstChild("ClubPanel") :: Frame?
            if panel then
                tween(panel, 0.2, {
                    Size = UDim2.new(0, 520, 0, 460),
                    Position = UDim2.new(0.5, -260, 0.5, -230),
                    BackgroundTransparency = 0.8,
                })
            end
            task.delay(0.2, function()
                overlay.Visible = false
            end)
        end
    end
end

return ClubUI
