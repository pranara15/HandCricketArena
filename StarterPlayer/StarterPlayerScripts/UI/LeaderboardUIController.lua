--[[
    LeaderboardUIController.client.lua
    ══════════════════════════════════════════════════════════════════
    Listens for LeaderboardUpdate RemoteEvents and populates the
    LeaderboardPanel ScreenGui with fresh data.

    Also handles opening and closing the panel when the Leaderboard
    button is pressed (wired via HUDController's signal).

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > LeaderboardUIController
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local MathUtil    = require(Shared:WaitForChild("Utilities"):WaitForChild("MathUtil"))
local TweenUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))

local LocalPlayer = Players.LocalPlayer
local GUI         = LocalPlayer.PlayerGui

local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))

local LeaderboardUIController = {}

-- Maps board name → column ID in the LeaderboardPanel
local BOARD_TO_COL = {
    ["Top Wins"]      = "TopWins",
    ["Most Wins"]     = "TopWins",
    ["Top Rank"]      = "TopRank",
    ["Top MMR"]       = "TopRank",
    ["Highest Level"] = "HighestLevel",
    ["Best Streak"]   = "HighestLevel",
    ["Top Coins"]     = "TopCoins",
}

-- ─── Populate a single column ─────────────────────────────────────────────────
local function populateColumn(colId: string, entries: { any })
    local lbGui = GUI:FindFirstChild("LeaderboardPanel") :: ScreenGui?
    if not lbGui then return end
    local bg  = lbGui:FindFirstChild("BG")
    if not bg  then return end
    local col = bg:FindFirstChild(colId .. "Col")
    if not col then return end
    local rows = col:FindFirstChild("Rows")
    if not rows then return end

    for i = 1, 5 do
        local rowBg = rows:FindFirstChild("Row" .. i) :: Frame?
        if not rowBg then continue end

        local entry = entries[i] or { Rank = i, Username = "---", Value = 0 }

        local nameLabel  = rowBg:FindFirstChild("Name")  :: TextLabel?
        local valueLabel = rowBg:FindFirstChild("Value") :: TextLabel?

        if nameLabel  then nameLabel.Text  = entry.Username or "---" end
        if valueLabel then valueLabel.Text = MathUtil.formatNumber(entry.Value or 0) end
    end
end

-- ─── Populate all columns from defaults ───────────────────────────────────────
local function populateAllDefaults()
    local placeholders = GameConfig.PLACEHOLDER_BOARD_DATA or {}
    for boardName, colId in pairs(BOARD_TO_COL) do
        local rows = placeholders[boardName]
        if rows and type(rows) == "table" and #rows > 0 then
            local entries = {}
            for i, r in ipairs(rows) do
                table.insert(entries, { Rank = i, Username = r[1], Value = r[2] })
            end
            populateColumn(colId, entries)
        end
    end
end

-- ─── Panel Open / Close Animation ────────────────────────────────────────────
local _panelOpen = false

local function openPanel()
    _panelOpen = true
    local sg = GUI:FindFirstChild("LeaderboardPanel") :: ScreenGui?
    if not sg then return end
    sg.Enabled = true
    populateAllDefaults()

    local bg = sg:FindFirstChild("BG")
    if bg then
        -- Ensure BG is immediately visible (don't hide it first)
        if bg:IsA("CanvasGroup") then
            bg.GroupTransparency = 0
            bg.Size = UDim2.new(0, 800, 0, 500)
        else
            bg.BackgroundTransparency = 0.06
            bg.Size = UDim2.new(0, 800, 0, 500)
        end
    end

    -- Fetch fresh data asynchronously
    task.spawn(function()
        local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
        for _, bName in ipairs({ "Top Wins", "Top Rank", "Highest Level", "Top Coins" }) do
            local ok, result = Net.invokeServer(Enums.RemoteFunction.GetLeaderboardData, bName)
            if ok and result and result.Entries and #result.Entries > 0 then
                local colId = BOARD_TO_COL[bName]
                if colId then
                    populateColumn(colId, result.Entries)
                end
            end
        end
    end)
end

local function closePanel()
    _panelOpen = false
    local sg = GUI:FindFirstChild("LeaderboardPanel") :: ScreenGui?
    if not sg then return end
    local bg = sg:FindFirstChild("BG")
    if bg then
        if bg:IsA("CanvasGroup") then
            TweenUtil.play(bg, "Smooth", { GroupTransparency = 1, Size = UDim2.new(0,700,0,430) })
        else
            TweenUtil.play(bg, "Smooth", { BackgroundTransparency = 1, Size = UDim2.new(0,700,0,430) })
        end
        task.delay(0.25, function()
            if sg and not _panelOpen then sg.Enabled = false end
        end)
    else
        sg.Enabled = false
    end
end

local function togglePanel()
    local sg = GUI:FindFirstChild("LeaderboardPanel") :: ScreenGui?
    if sg and sg.Enabled and _panelOpen then
        closePanel()
    else
        openPanel()
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function LeaderboardUIController.init()
    populateAllDefaults()

    local Remotes  = ReplicatedStorage:WaitForChild("Remotes", 15)
    local Events   = Remotes:WaitForChild("Events", 10)
    local lbRE     = Events:WaitForChild(Enums.RemoteEvent.LeaderboardUpdate, 10) :: RemoteEvent

    lbRE.OnClientEvent:Connect(function(data: { Board: string, Entries: { any } })
        local colId = BOARD_TO_COL[data.Board]
        if colId then
            populateColumn(colId, data.Entries)
        end
    end)

    -- Wire close button
    task.spawn(function()
        local sg = GUI:FindFirstChild("LeaderboardPanel") or GUI:WaitForChild("LeaderboardPanel", 10) :: ScreenGui?
        if not sg then return end
        local bg  = sg:FindFirstChild("BG")
        local cls = bg and bg:FindFirstChild("CloseBtn") :: TextButton?
        if cls then
            cls.ZIndex = 30
            cls.Active = true
            cls.Activated:Connect(closePanel)
        end
    end)

    SignalBus:Connect("OpenLeaderboardUI", function()
        openPanel()
    end)
    SignalBus:Connect("ToggleLeaderboardUI", function()
        togglePanel()
    end)

    print("[LeaderboardUIController] Initialised.")
end

LeaderboardUIController.open   = openPanel
LeaderboardUIController.close  = closePanel
LeaderboardUIController.toggle = togglePanel

return LeaderboardUIController
