--[[
    HallOfFameUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 7: Hall of Fame & Global Leaderboard UI — Client-Side Module.

    CREATES:
      • HallOfFamePanel — Tabbed display of:
        ├─ "Hall of Fame" tab: Season champions per category
        ├─ "Global Leaders" tab: Live leaderboard boards (MMR, Wins, Runs, etc.)
        └─ "Club Rankings" tab: Club XP and Club Wins leaderboards

    CONNECTS TO:
      • GlobalLeaderboardUpdate RemoteEvent (Server → Client: LB snapshot push)
      • HallOfFameData RemoteEvent (Server → Client: HoF push)
      • GetGlobalLeaderboard RemoteFunction (fetch specific board)
      • GetHallOfFame RemoteFunction (fetch HoF records)

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > HallOfFameUI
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
local DARK   = Color3.fromRGB(8,   14,  38)
local NAVY   = Color3.fromRGB(10,  20,  55)
local GOLD   = Color3.fromRGB(255, 215, 0)
local WHITE  = Color3.fromRGB(240, 240, 240)
local PURPLE = Color3.fromRGB(160, 80,  255)
local SILVER = Color3.fromRGB(190, 195, 210)

-- ─── State ────────────────────────────────────────────────────────────────────
local HallOfFameUI = {}
local _screenGui: ScreenGui?   = nil
local _lbData: table           = {}  -- boardId → { Entries }
local _hofData: table          = {}  -- category → { Rank, Name, Value }
local _selectedBoard: string   = "TopMMR"
local _selectedTab: string     = "HallOfFame"

-- ─── Helpers ──────────────────────────────────────────────────────────────────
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
    l.BackgroundTransparency = 1; l.Text = text; l.TextColor3 = color or WHITE
    l.Font = font or Enum.Font.GothamBold; l.TextScaled = true
    l.TextXAlignment = xa or Enum.TextXAlignment.Left; l.Parent = parent; return l
end

local function tween(obj, t, props)
    TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

-- Rank medal color
local function rankColor(rank: number): Color3
    if rank == 1 then return Color3.fromRGB(255, 215, 0)    -- Gold
    elseif rank == 2 then return Color3.fromRGB(190, 195, 215) -- Silver
    elseif rank == 3 then return Color3.fromRGB(180, 110, 60)  -- Bronze
    else return Color3.fromRGB(140, 150, 175) end
end

local function rankIcon(rank: number): string
    return rank == 1 and "🥇" or rank == 2 and "🥈" or rank == 3 and "🥉" or ("#" .. tostring(rank))
end

-- Build a leaderboard entry row
local function buildLbRow(parent: Instance, rank: number, name: string, value: number, unit: string?)
    local row = frame(parent, "Row_"..rank,
        UDim2.new(1,-8,0,36), UDim2.new(0,4,0,0),
        rank <= 3 and Color3.fromRGB(18, 28, 70) or Color3.fromRGB(14, 22, 55), 0)
    corner(row, 8)
    if rank == 1 then stroke(row, 1.5, GOLD) end

    local rLbl = label(row, "Rank", rankIcon(rank),
        UDim2.new(0,40,1,0), UDim2.new(0,8,0,0), rankColor(rank), Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    rLbl.ZIndex = (row.ZIndex or 1) + 1

    local nLbl = label(row, "Name", name or "Unknown",
        UDim2.new(1,-120,1,0), UDim2.new(0,52,0,0), WHITE, Enum.Font.Gotham, Enum.TextXAlignment.Left)
    nLbl.ZIndex = (row.ZIndex or 1) + 1

    local vLbl = label(row, "Value", tostring(value) .. (unit and (" " .. unit) or ""),
        UDim2.new(0,80,1,0), UDim2.new(1,-88,0,0), rankColor(rank), Enum.Font.GothamBold, Enum.TextXAlignment.Right)
    vLbl.ZIndex = (row.ZIndex or 1) + 1
end

-- ─── Build Panel ──────────────────────────────────────────────────────────────
local function buildHallOfFamePanel(screen: ScreenGui)
    local overlay = frame(screen, "HoFOverlay",
        UDim2.new(1,0,1,0), UDim2.new(0,0,0,0), Color3.fromRGB(0,0,0), 0.55)
    overlay.ZIndex = 40; overlay.Visible = false

    local panel = frame(overlay, "HoFPanel",
        UDim2.new(0,600,0,560), UDim2.new(0.5,-300,0.5,-280), DARK, 0)
    panel.ZIndex = 41; corner(panel, 16); stroke(panel, 2, PURPLE)

    -- Gradient header
    local header = frame(panel, "Header", UDim2.new(1,0,0,56), UDim2.new(0,0,0,0),
        Color3.fromRGB(30, 10, 70), 0)
    header.ZIndex = 42; corner(header, 14)
    local grad = Instance.new("UIGradient"); grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(50, 15, 110)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 8, 55)),
    }); grad.Rotation = 90; grad.Parent = header

    label(header, "Title", "🏆  HALL OF FAME  &  LEADERBOARDS",
        UDim2.new(1,-60,1,0), UDim2.new(0,16,0,0), GOLD, Enum.Font.GothamBold).ZIndex = 43

    local closeBtn = Instance.new("TextButton")
    closeBtn.Text = "✕"; closeBtn.Size = UDim2.new(0,36,0,36); closeBtn.Position = UDim2.new(1,-46,0,10)
    closeBtn.BackgroundColor3 = Color3.fromRGB(180,40,40); closeBtn.TextColor3 = WHITE
    closeBtn.Font = Enum.Font.BuilderSansBold; closeBtn.RichText = true; closeBtn.TextScaled = false
    closeBtn.TextSize = 18; closeBtn.BorderSizePixel = 0
    closeBtn.ZIndex = 43; closeBtn.Parent = header; corner(closeBtn, 8)
    closeBtn.Activated:Connect(function() HallOfFameUI.hide() end)

    -- Main tab row
    local tabNames = { "HallOfFame", "GlobalLeaders", "ClubRankings" }
    local tabLabels = { "🏆 Hall of Fame", "🌐 Global Leaders", "🏅 Club Rankings" }
    local tabBtns = {}

    local tabRow = frame(panel, "TabRow", UDim2.new(1,0,0,40), UDim2.new(0,0,0,58),
        Color3.fromRGB(12, 20, 55), 0)
    tabRow.ZIndex = 42
    local tabLayout = Instance.new("UIListLayout"); tabLayout.FillDirection = Enum.FillDirection.Horizontal
    tabLayout.Padding = UDim.new(0,4); tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center; tabLayout.Parent = tabRow

    for i, tn in ipairs(tabNames) do
        local tb = Instance.new("TextButton")
        tb.Name = "Tab_"..tn; tb.Text = tabLabels[i]
        tb.Size = UDim2.new(0,168,0,32); tb.BackgroundColor3 = NAVY; tb.TextColor3 = WHITE
        tb.Font = Enum.Font.GothamBold; tb.TextScaled = true; tb.BorderSizePixel = 0
        tb.ZIndex = 43; tb.Parent = tabRow; corner(tb, 8)
        tabBtns[tn] = tb
    end

    -- Content area
    local content = frame(panel, "Content",
        UDim2.new(1,-20,0,440), UDim2.new(0,10,0,104),
        Color3.fromRGB(12, 20, 52), 0.3)
    content.ZIndex = 42; corner(content, 10)

    -- ─ Hall of Fame Page ──────────────────────────────────────────
    local hofPage = frame(content, "HoFPage", UDim2.new(1,0,1,0), UDim2.new(0,0,0,0), Color3.new(), 1)
    hofPage.ZIndex = 43

    local seasonLabel = label(hofPage, "Season", "Season Champions",
        UDim2.new(1,-20,0,24), UDim2.new(0,10,0,10),
        GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    seasonLabel.ZIndex = 44

    local hofScroll = Instance.new("ScrollingFrame")
    hofScroll.Name = "HoFScroll"; hofScroll.Size = UDim2.new(1,-10,1,-42)
    hofScroll.Position = UDim2.new(0,5,0,38); hofScroll.BackgroundTransparency = 1
    hofScroll.BorderSizePixel = 0; hofScroll.ScrollBarThickness = 4
    hofScroll.ScrollBarImageColor3 = GOLD; hofScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    hofScroll.CanvasSize = UDim2.new(0,0,0,0); hofScroll.ZIndex = 44; hofScroll.Parent = hofPage
    local hofLayout = Instance.new("UIListLayout"); hofLayout.Padding = UDim.new(0,6); hofLayout.Parent = hofScroll

    -- ─ Global Leaders Page ────────────────────────────────────────
    local globalPage = frame(content, "GlobalPage", UDim2.new(1,0,1,0), UDim2.new(0,0,0,0), Color3.new(), 1)
    globalPage.ZIndex = 43; globalPage.Visible = false

    -- Board selector
    local selectorRow = frame(globalPage, "BoardRow",
        UDim2.new(1,0,0,36), UDim2.new(0,0,0,0),
        Color3.fromRGB(12, 20, 55), 0.3)
    selectorRow.ZIndex = 44
    local sLayout = Instance.new("UIListLayout"); sLayout.FillDirection = Enum.FillDirection.Horizontal
    sLayout.Padding = UDim.new(0,4); sLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    sLayout.VerticalAlignment = Enum.VerticalAlignment.Center; sLayout.Parent = selectorRow

    local playerBoards = { "TopMMR", "TopWins", "TopWinStreak", "TopRuns", "TopWickets" }
    local boardSelectorBtns = {}

    local globalScroll = Instance.new("ScrollingFrame")
    globalScroll.Name = "GlobalScroll"; globalScroll.Size = UDim2.new(1,-10,1,-44)
    globalScroll.Position = UDim2.new(0,5,0,40); globalScroll.BackgroundTransparency = 1
    globalScroll.BorderSizePixel = 0; globalScroll.ScrollBarThickness = 4
    globalScroll.ScrollBarImageColor3 = GOLD; globalScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    globalScroll.CanvasSize = UDim2.new(0,0,0,0); globalScroll.ZIndex = 44; globalScroll.Parent = globalPage
    local globalLayout = Instance.new("UIListLayout"); globalLayout.Padding = UDim.new(0,4); globalLayout.Parent = globalScroll

    local function refreshGlobalBoard(boardId: string)
        _selectedBoard = boardId
        for _, c in ipairs(globalScroll:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        local boardCfg
        for _, bc in ipairs(GameConfig.GLOBAL_LEADERBOARDS and GameConfig.GLOBAL_LEADERBOARDS.BOARDS or {}) do
            if bc.Id == boardId then boardCfg = bc break end
        end
        local unit = boardCfg and boardCfg.Unit or ""
        local data = _lbData[boardId]
        if not data or not data.Entries or #data.Entries == 0 then
            local noDataLbl = label(globalScroll, "NoData", "No data yet. Play matches to appear here!",
                UDim2.new(1,-20,0,40), UDim2.new(0,10,0,10),
                Color3.fromRGB(150,160,195), Enum.Font.Gotham, Enum.TextXAlignment.Center)
            noDataLbl.TextScaled = false; noDataLbl.TextSize = 14
            return
        end
        for _, e in ipairs(data.Entries) do
            buildLbRow(globalScroll, e.Rank, e.Name, e.Value, unit)
        end
        -- Update selector button highlight
        for bid, btn in pairs(boardSelectorBtns) do
            btn.BackgroundColor3 = (bid == boardId) and GOLD or NAVY
            btn.TextColor3       = (bid == boardId) and DARK or WHITE
        end
    end

    for _, boardId in ipairs(playerBoards) do
        local boardCfg
        for _, bc in ipairs(GameConfig.GLOBAL_LEADERBOARDS and GameConfig.GLOBAL_LEADERBOARDS.BOARDS or {}) do
            if bc.Id == boardId then boardCfg = bc break end
        end
        local btnLabel = boardCfg and boardCfg.Icon or boardId
        local tb = Instance.new("TextButton")
        tb.Name = "Sel_"..boardId; tb.Text = btnLabel
        tb.Size = UDim2.new(0,62,0,28); tb.BackgroundColor3 = NAVY; tb.TextColor3 = WHITE
        tb.Font = Enum.Font.GothamBold; tb.TextScaled = true; tb.BorderSizePixel = 0
        tb.ZIndex = 45; tb.Parent = selectorRow; corner(tb, 6)
        boardSelectorBtns[boardId] = tb
        tb.Activated:Connect(function() refreshGlobalBoard(boardId) end)
    end

    -- ─ Club Rankings Page ─────────────────────────────────────────
    local clubPage = frame(content, "ClubPage", UDim2.new(1,0,1,0), UDim2.new(0,0,0,0), Color3.new(), 1)
    clubPage.ZIndex = 43; clubPage.Visible = false

    local clubTabRow = frame(clubPage, "ClubTabRow",
        UDim2.new(1,0,0,34), UDim2.new(0,0,0,0), Color3.fromRGB(12,20,55), 0.3)
    clubTabRow.ZIndex = 44
    local ctLayout = Instance.new("UIListLayout"); ctLayout.FillDirection = Enum.FillDirection.Horizontal
    ctLayout.Padding = UDim.new(0,6); ctLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    ctLayout.VerticalAlignment = Enum.VerticalAlignment.Center; ctLayout.Parent = clubTabRow

    local clubScroll = Instance.new("ScrollingFrame")
    clubScroll.Name = "ClubScroll"; clubScroll.Size = UDim2.new(1,-10,1,-42)
    clubScroll.Position = UDim2.new(0,5,0,40); clubScroll.BackgroundTransparency = 1
    clubScroll.BorderSizePixel = 0; clubScroll.ScrollBarThickness = 4
    clubScroll.ScrollBarImageColor3 = GOLD; clubScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    clubScroll.CanvasSize = UDim2.new(0,0,0,0); clubScroll.ZIndex = 44; clubScroll.Parent = clubPage
    local clubLayout = Instance.new("UIListLayout"); clubLayout.Padding = UDim.new(0,4); clubLayout.Parent = clubScroll

    local clubBoards = { { Id = "ClubXP", Label = "🏅 Club XP" }, { Id = "ClubWins", Label = "🏆 Club Wins" } }
    local selectedClubBoard = "ClubXP"

    local function refreshClubBoard(boardId: string)
        selectedClubBoard = boardId
        for _, c in ipairs(clubScroll:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        local boardCfg
        for _, bc in ipairs(GameConfig.GLOBAL_LEADERBOARDS and GameConfig.GLOBAL_LEADERBOARDS.BOARDS or {}) do
            if bc.Id == boardId then boardCfg = bc break end
        end
        local unit = boardCfg and boardCfg.Unit or ""
        local data = _lbData[boardId]
        if not data or not data.Entries or #data.Entries == 0 then
            local noDataLbl = label(clubScroll, "NoData", "No clubs ranked yet. Create a club and play!",
                UDim2.new(1,-20,0,40), UDim2.new(0,10,0,10),
                Color3.fromRGB(150,160,195), Enum.Font.Gotham, Enum.TextXAlignment.Center)
            noDataLbl.TextScaled = false; noDataLbl.TextSize = 14
            return
        end
        for _, e in ipairs(data.Entries) do
            buildLbRow(clubScroll, e.Rank, e.Name, e.Value, unit)
        end
    end

    for _, cb in ipairs(clubBoards) do
        local tb = Instance.new("TextButton")
        tb.Name = "CTab_"..cb.Id; tb.Text = cb.Label
        tb.Size = UDim2.new(0,160,0,28); tb.BackgroundColor3 = NAVY; tb.TextColor3 = WHITE
        tb.Font = Enum.Font.GothamBold; tb.TextScaled = true; tb.BorderSizePixel = 0
        tb.ZIndex = 45; tb.Parent = clubTabRow; corner(tb, 6)
        tb.Activated:Connect(function() refreshClubBoard(cb.Id) end)
    end

    -- ─ Hall of Fame data refresh ──────────────────────────────────
    local function refreshHoFPage(hofRecords: table?)
        for _, c in ipairs(hofScroll:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        if not hofRecords or next(hofRecords) == nil then
            local lbl = label(hofScroll, "Empty", "Hall of Fame records will appear at season end.",
                UDim2.new(1,-20,0,60), UDim2.new(0,10,0,10),
                Color3.fromRGB(150,160,195), Enum.Font.Gotham, Enum.TextXAlignment.Center)
            lbl.TextScaled = false; lbl.TextSize = 14
            return
        end
        local categoryLabels = {
            TopMMR          = { "🏆 Season Champion (MMR)",   "MMR"     },
            HighestMMR      = { "📈 Highest MMR Achieved",     "MMR"     },
            TopWinStreak    = { "🔥 Longest Win Streak",       "Wins"    },
            TopClub         = { "🏅 Top Club (XP)",            "XP"      },
            TopRuns         = { "🏏 Top Runs (Season)",        "Runs"    },
            TopWickets      = { "⚡ Top Wickets (Season)",     "Wickets" },
        }
        for cat, entry in pairs(hofRecords) do
            local catInfo = categoryLabels[cat] or { cat, "" }
            local sectionHdr = frame(hofScroll, "HDR_"..cat,
                UDim2.new(1,-8,0,26), UDim2.new(0,4,0,0),
                Color3.fromRGB(30, 15, 70), 0)
            corner(sectionHdr, 6)
            label(sectionHdr, "CatName", catInfo[1],
                UDim2.new(1,-10,1,0), UDim2.new(0,8,0,0), GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
                .TextScaled = false

            if entry then
                buildLbRow(hofScroll, entry.Rank or 1, entry.Name or "Unknown", entry.Value or 0, catInfo[2])
            end
        end
    end

    -- ─ Tab switching ──────────────────────────────────────────────
    local tabPages = { HallOfFame = hofPage, GlobalLeaders = globalPage, ClubRankings = clubPage }

    local function switchMainTab(tabName: string)
        _selectedTab = tabName
        for tn, pg in pairs(tabPages) do pg.Visible = (tn == tabName) end
        for tn, tb in pairs(tabBtns) do
            tb.BackgroundColor3 = (tn == tabName) and PURPLE or NAVY
            tb.TextColor3       = (tn == tabName) and WHITE   or SILVER
        end
        if tabName == "GlobalLeaders" then refreshGlobalBoard(_selectedBoard) end
        if tabName == "ClubRankings"  then refreshClubBoard(selectedClubBoard) end
    end
    switchMainTab("HallOfFame")

    for tn, tb in pairs(tabBtns) do
        local capTn = tn
        tb.Activated:Connect(function() switchMainTab(capTn) end)
    end

    -- ─ Remote listeners ──────────────────────────────────────────
    task.spawn(function()
        local lbRE = getEvent(Enums.RemoteEvent.GlobalLeaderboardUpdate or "GlobalLeaderboardUpdate")
        if lbRE then
            lbRE.OnClientEvent:Connect(function(boards: table)
                _lbData = boards or {}
                if _selectedTab == "GlobalLeaders" then refreshGlobalBoard(_selectedBoard) end
                if _selectedTab == "ClubRankings"  then refreshClubBoard(selectedClubBoard) end
            end)
        end

        local hofRE = getEvent(Enums.RemoteEvent.HallOfFameData or "HallOfFameData")
        if hofRE then
            hofRE.OnClientEvent:Connect(function(data: table)
                if data and data.Records then
                    _hofData = data.Records
                    if _selectedTab == "HallOfFame" then refreshHoFPage(_hofData) end
                end
            end)
        end
    end)

    -- Initial load
    task.spawn(function()
        local rf = getFunction(Enums.RemoteFunction.GetHallOfFame or "GetHallOfFame")
        if rf then
            local ok, hofRec = pcall(function() return rf:InvokeServer() end)
            if ok and hofRec then
                _hofData = hofRec
                refreshHoFPage(_hofData)
            end
        end
    end)

    return overlay
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function HallOfFameUI.build()
    local screen = Instance.new("ScreenGui")
    screen.Name = "HoFScreen"; screen.ResetOnSpawn = false
    screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; screen.Parent = PlayerGui
    _screenGui = screen
    return buildHallOfFamePanel(screen)
end

function HallOfFameUI.show()
    if _screenGui then
        local ov = _screenGui:FindFirstChild("HoFOverlay") :: Frame?
        if ov then
            ov.Visible = true
            ov.BackgroundTransparency = 1
            tween(ov, 0.25, { BackgroundTransparency = 0.55 })

            local panel = ov:FindFirstChild("HoFPanel") :: Frame?
            if panel then
                panel.Size = UDim2.new(0, 540, 0, 500)
                panel.Position = UDim2.new(0.5, -270, 0.5, -250)
                panel.BackgroundTransparency = 0
                tween(panel, 0.35, {
                    Size = UDim2.new(0, 600, 0, 560),
                    Position = UDim2.new(0.5, -300, 0.5, -280),
                })
            end
        end
    end
end

function HallOfFameUI.hide()
    if _screenGui then
        local ov = _screenGui:FindFirstChild("HoFOverlay") :: Frame?
        if ov then
            tween(ov, 0.2, { BackgroundTransparency = 1 })
            local panel = ov:FindFirstChild("HoFPanel") :: Frame?
            if panel then
                tween(panel, 0.2, {
                    Size = UDim2.new(0, 540, 0, 500),
                    Position = UDim2.new(0.5, -270, 0.5, -250),
                    BackgroundTransparency = 0.8,
                })
            end
            task.delay(0.2, function()
                ov.Visible = false
            end)
        end
    end
end

return HallOfFameUI
