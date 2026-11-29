--[[
    MissionUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4: Daily & Weekly missions panel UI.

    RESPONSIBILITIES:
      • Displays daily & weekly missions list
      • Progress bars for active missions
      • Interactive CLAIM buttons for completed missions
      • Emits ClaimMission RemoteEvent to server

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > MissionUI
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

local MissionUI = {}
local _initialized = false
local _screenGui: ScreenGui? = nil
local _mainFrame: Frame?     = nil
local _gridFrame: ScrollingFrame? = nil
local _selectedTab = "Daily"
local _missionsData = {
    Daily = (GameConfig.PROGRESSION and GameConfig.PROGRESSION.MISSIONS and GameConfig.PROGRESSION.MISSIONS.Daily) or {},
    Weekly = (GameConfig.PROGRESSION and GameConfig.PROGRESSION.MISSIONS and GameConfig.PROGRESSION.MISSIONS.Weekly) or {},
}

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
    l.TextSize = fontSize or 15; l.Font = Enum.Font.GothamBold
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
    _screenGui.Name = "MissionGui"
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
    backdrop.BackgroundTransparency = 0.5
    backdrop.Text = ""
    backdrop.AutoButtonColor = false
    backdrop.BorderSizePixel = 0
    backdrop.ZIndex = 1
    backdrop.Parent = _screenGui
    backdrop.Activated:Connect(function()
        MissionUI.close()
    end)

    -- Main Container (ZIndex = 2, Active = true absorbs clicks)
    local main = frame(_screenGui, "MainFrame", UDim2.new(0, 680, 0, 520), UDim2.new(0.5, -340, 0.5, -260), DARK, 0.05)
    main.Active = true
    main.ZIndex = 2
    corner(main, 16)
    stroke(main, GOLD, 2)
    _mainFrame = main

    -- Header
    label(main, "Title", "🎯 MISSIONS", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 10), GOLD, 22)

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
    closeBtn.Parent = main
    corner(closeBtn, 18)
    closeBtn.Activated:Connect(function() MissionUI.close() end)

    -- Category Tab Bar
    local tabs = frame(main, "TabBar", UDim2.new(1, -32, 0, 36), UDim2.new(0, 16, 0, 56), NAVY, 0.3)
    corner(tabs, 8)

    local categories = { "Daily", "Weekly" }
    local tabW = 1 / #categories

    for i, cat in ipairs(categories) do
        local btn = Instance.new("TextButton")
        btn.Name = "Tab_" .. cat
        btn.Size = UDim2.new(tabW, -4, 1, -4)
        btn.Position = UDim2.new((i - 1) * tabW, 2, 0, 2)
        btn.Text = cat .. " Missions"
        btn.TextColor3 = (_selectedTab == cat) and GOLD or WHITE
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 14
        btn.BackgroundColor3 = (_selectedTab == cat) and Color3.fromRGB(40, 50, 90) or Color3.fromRGB(20, 26, 50)
        btn.BorderSizePixel = 0
        btn.Parent = tabs
        corner(btn, 6)

        btn.Activated:Connect(function()
            _selectedTab = cat
            MissionUI.refreshGrid()
        end)
    end

    -- Scrolling Frame
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "Scroll"
    scroll.Size = UDim2.new(1, -32, 0, 400)
    scroll.Position = UDim2.new(0, 16, 0, 102)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 6
    scroll.ScrollBarImageColor3 = GOLD
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.Parent = main
    _gridFrame = scroll
end

-- ─── Refresh Grid ─────────────────────────────────────────────────────────────
function MissionUI.refreshGrid()
    if not _gridFrame then return end
    _gridFrame:ClearAllChildren()

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 10)
    layout.Parent = _gridFrame

    local list = (_selectedTab == "Daily") and (_missionsData.Daily or {}) or (_missionsData.Weekly or {})

    for _, m in ipairs(list) do
        local itemCard = frame(_gridFrame, "Mission_" .. m.Id, UDim2.new(1, -8, 0, 85), UDim2.new(), Color3.fromRGB(22, 30, 60), 0)
        itemCard.ZIndex = 3
        corner(itemCard, 12)
        stroke(itemCard, m.Completed and Color3.fromRGB(60, 200, 90) or GOLD, 1)

        -- Title & Description
        label(itemCard, "Title", m.Title, UDim2.new(0.5, 0, 0, 22), UDim2.new(0, 16, 0, 10), WHITE, 15, Enum.TextXAlignment.Left)
        label(itemCard, "Desc", m.Description, UDim2.new(0.5, 0, 0, 20), UDim2.new(0, 16, 0, 32), GREY, 12, Enum.TextXAlignment.Left)

        -- Progress Bar
        local barBg = frame(itemCard, "BarBg", UDim2.new(0.5, 0, 0, 10), UDim2.new(0, 16, 0, 58), Color3.fromRGB(15, 20, 40), 0)
        barBg.ZIndex = 4
        corner(barBg, 5)

        local pct = math.clamp((m.Progress or 0) / math.max(1, m.Target or 1), 0, 1)
        local barFill = frame(barBg, "BarFill", UDim2.new(pct, 0, 1, 0), UDim2.new(), GOLD, 0)
        barFill.ZIndex = 4
        corner(barFill, 5)

        label(itemCard, "ProgText", ("%d / %d"):format(m.Progress or 0, m.Target or 1), UDim2.new(0.2, 0, 0, 18), UDim2.new(0.5, 24, 0, 54), GREY, 11, Enum.TextXAlignment.Left)

        -- Rewards Text
        local rText = ("🪙 %d  •  ⭐ %d"):format(m.RewardCoins or 0, m.RewardXP or 0)
        label(itemCard, "Rewards", rText, UDim2.new(0.3, -12, 0, 20), UDim2.new(0.7, 0, 0, 10), GOLD, 13, Enum.TextXAlignment.Right)

        -- Action Button (Claim / In Progress / Claimed)
        local claimBtn = Instance.new("TextButton")
        claimBtn.Name = "ClaimBtn"
        claimBtn.Size = UDim2.new(0, 130, 0, 32)
        claimBtn.Position = UDim2.new(1, -142, 0, 38)
        claimBtn.Font = Enum.Font.GothamBold
        claimBtn.TextSize = 12
        claimBtn.BorderSizePixel = 0
        claimBtn.ZIndex = 4
        claimBtn.Active = true
        claimBtn.Parent = itemCard
        corner(claimBtn, 8)

        if m.Claimed then
            claimBtn.Text = "CLAIMED ✓"
            claimBtn.TextColor3 = WHITE
            claimBtn.BackgroundColor3 = Color3.fromRGB(30, 40, 60)
        elseif m.Completed then
            claimBtn.Text = "CLAIM REWARD 🎁"
            claimBtn.TextColor3 = DARK
            claimBtn.BackgroundColor3 = Color3.fromRGB(60, 200, 90)

            claimBtn.Activated:Connect(function()
                local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                Net.fireServer(Enums.RemoteEvent.ClaimMission, { MissionId = m.Id })
                task.delay(0.4, MissionUI.fetchAndRefresh)
            end)
        else
            claimBtn.Text = "IN PROGRESS"
            claimBtn.TextColor3 = GREY
            claimBtn.BackgroundColor3 = Color3.fromRGB(25, 32, 55)
        end
    end

    _gridFrame.CanvasSize = UDim2.new(0, 0, 0, #list * 95 + 20)
end

function MissionUI.fetchAndRefresh()
    local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local ok, data = Net.invokeServer(Enums.RemoteFunction.GetMissionsData)
    if ok and data and (data.Daily or data.Weekly) then
        _missionsData = data
        MissionUI.refreshGrid()
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function MissionUI.init()
    if _initialized then return end
    _initialized = true
    buildScreen()

    SignalBus:Connect(Enums.Signal.OpenMissionsUI, function()
        MissionUI.open()
    end)
    SignalBus:Connect("OpenMissionsUI", function()
        MissionUI.open()
    end)

    print("[MissionUI] Initialized.")
end

function MissionUI.open()
    buildScreen()
    if not _screenGui or not _mainFrame then return end
    _screenGui.Enabled = true

    local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
    if backdrop then
        backdrop.BackgroundTransparency = 1
        TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 0.55 }, 0.25)
    end

    _mainFrame.Size = UDim2.new(0, 620, 0, 480)
    _mainFrame.Position = UDim2.new(0.5, -310, 0.5, -240)
    _mainFrame.BackgroundTransparency = 0.05
    TweenUtil.play(_mainFrame, "Spring", {
        Size = UDim2.new(0, 680, 0, 520),
        Position = UDim2.new(0.5, -340, 0.5, -260),
    }, 0.35)

    MissionUI.refreshGrid()
    task.spawn(MissionUI.fetchAndRefresh)
end

function MissionUI.close()
    if _screenGui and _mainFrame then
        local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
        if backdrop then
            TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 1 }, 0.2)
        end
        TweenUtil.play(_mainFrame, "Smooth", {
            Size = UDim2.new(0, 620, 0, 480),
            Position = UDim2.new(0.5, -310, 0.5, -240),
            BackgroundTransparency = 0.8,
        }, 0.2)
        task.delay(0.2, function()
            if _screenGui then _screenGui.Enabled = false end
        end)
    end
end

return MissionUI
