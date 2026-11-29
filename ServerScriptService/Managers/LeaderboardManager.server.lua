--[[
    LeaderboardManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Leaderboard framework for Hand Cricket Arena — Phase 1.

    Creates the leaderboard billboard structures in the world (via
    LeaderboardManager.buildBoards) and periodically pushes placeholder
    data to all clients via the LeaderboardUpdate RemoteEvent.

    DataStore integration is intentionally omitted — this is the
    framework; data will be wired in Phase 2.

    Location in Studio: ServerScriptService > Managers > LeaderboardManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

-- Wait for remotes to be created by RemoteService
local Remotes    = ReplicatedStorage:WaitForChild("Remotes", 15)
local Events     = Remotes:WaitForChild("Events", 10)
local lbUpdateRE = Events:WaitForChild(Enums.RemoteEvent.LeaderboardUpdate, 10) :: RemoteEvent

local LeaderboardManager = {}

-- ─── Board Display Data ──────────────────────────────────────────────────────
-- Prefer live data from GlobalLeaderboardManager (Phase 7).
-- Falls back to PLACEHOLDER_BOARD_DATA when live data is not yet available
-- (first few minutes after server start, or Studio without DataStore access).
local boardData: { [string]: { any } } = {}

local function buildPlaceholderData()
    for boardName, rows in pairs(GameConfig.PLACEHOLDER_BOARD_DATA) do
        boardData[boardName] = {}
        for i, row in ipairs(rows) do
            boardData[boardName][i] = {
                Rank     = i,
                Username = row[1],
                Value    = row[2],
                UserId   = 0,
            }
        end
    end
end

local function refreshFromGlobalLeaderboard()
    local glbm = _G.GlobalLeaderboardManager
    if not glbm then return false end
    local refreshed = false
    -- Map GlobalLeaderboardManager board IDs to local board display names
    local boardMap = {
        ["TopMMR"]    = "Top MMR",
        ["TopRank"]   = "Top Rank",
        ["MostWins"]  = "Most Wins",
        ["BestStreak"]= "Best Streak",
    }
    for boardId, displayName in pairs(boardMap) do
        local ok, result = pcall(function()
            return glbm.getBoard(boardId)
        end)
        if ok and result and result.Entries and #result.Entries > 0 then
            boardData[displayName] = result.Entries
            refreshed = true
        end
    end
    return refreshed
end

-- Initial population: placeholder first, then live data when available
buildPlaceholderData()
task.delay(5, function()
    -- Give GlobalLeaderboardManager time to load its DataStore
    refreshFromGlobalLeaderboard()
end)

-- ─── Build Billboard Structures in World ──────────────────────────────────────
-- Called by LobbyManager after the lobby folder is set up.
function LeaderboardManager.buildBoards(lobbyFolder: Folder)
    local boardsFolder = Instance.new("Folder")
    boardsFolder.Name  = "Leaderboards"
    boardsFolder.Parent = lobbyFolder

    local function makeBoard(cfg: { [string]: any })
        local model      = Instance.new("Model")
        model.Name       = cfg.Name .. "Board"
        model.Parent     = boardsFolder

        -- Stand base
        local base      = Instance.new("Part")
        base.Name        = "Base"
        base.Size        = Vector3.new(10, 0.5, 2)
        base.CFrame      = CFrame.new(cfg.Position + Vector3.new(0, 0.25, 0))
        base.Anchored    = true
        base.BrickColor  = BrickColor.new("Dark stone grey")
        base.Material    = Enum.Material.SmoothPlastic
        base.Parent      = model

        -- Pole
        local pole       = Instance.new("Part")
        pole.Name        = "Pole"
        pole.Size        = Vector3.new(0.5, 14, 0.5)
        pole.CFrame      = CFrame.new(cfg.Position + Vector3.new(0, 7.5, 0))
        pole.Anchored    = true
        pole.BrickColor  = BrickColor.new("Medium stone grey")
        pole.Material    = Enum.Material.Metal
        pole.Parent      = model

        -- Board frame
        local frame      = Instance.new("Part")
        frame.Name       = "Frame"
        frame.Size       = Vector3.new(10, 8, 0.4)
        frame.CFrame     = CFrame.new(cfg.Position + Vector3.new(0, 15, 0))
        frame.Anchored   = true
        frame.BrickColor = BrickColor.new("Black")
        frame.Material   = Enum.Material.SmoothPlastic
        frame.Parent     = model

        -- SurfaceGui for content
        local sg         = Instance.new("SurfaceGui")
        sg.Name          = "LeaderboardGui"
        sg.Face          = Enum.NormalId.Front
        sg.SizingMode    = Enum.SurfaceGuiSizingMode.PixelsPerStud
        sg.PixelsPerStud = 50
        sg.Parent        = frame

        -- Header
        local header     = Instance.new("TextLabel")
        header.Name      = "Header"
        header.Size      = UDim2.new(1, 0, 0.18, 0)
        header.Position  = UDim2.new(0, 0, 0, 0)
        header.BackgroundColor3 = Color3.fromRGB(255, 200, 0)
        header.TextColor3       = Color3.fromRGB(15, 15, 25)
        header.Font              = Enum.Font.GothamBold
        header.TextScaled        = true
        local icon = cfg.Icon or "🏅"
        local title = cfg.Title or cfg.Name or "Leaderboard"
        header.Text              = icon .. "  " .. title
        header.Parent            = sg

        -- Rows container
        local rowsFrame  = Instance.new("Frame")
        rowsFrame.Name   = "Rows"
        rowsFrame.Size   = UDim2.new(1, 0, 0.82, 0)
        rowsFrame.Position = UDim2.new(0, 0, 0.18, 0)
        rowsFrame.BackgroundColor3 = Color3.fromRGB(12, 20, 45)
        rowsFrame.Parent = sg

        -- Create 5 row entries
        local entries = boardData[title] or boardData[cfg.Name] or {}
        for i = 1, 5 do
            local entry = entries[i] or { Rank = i, Username = "---", Value = 0 }
            local rowH  = 1 / 5
            local rowBg = Instance.new("Frame")
            rowBg.Size       = UDim2.new(1, 0, rowH, -2)
            rowBg.Position   = UDim2.new(0, 0, (i - 1) * rowH, 1)
            rowBg.BackgroundColor3 = i % 2 == 0
                and Color3.fromRGB(20, 35, 70)
                or  Color3.fromRGB(15, 25, 55)
            rowBg.BorderSizePixel = 0
            rowBg.Parent   = rowsFrame

            local rankLbl  = Instance.new("TextLabel")
            rankLbl.Size   = UDim2.new(0.12, 0, 1, 0)
            rankLbl.BackgroundTransparency = 1
            rankLbl.Text   = "#" .. entry.Rank
            rankLbl.TextColor3 = i <= 3
                and Color3.fromRGB(255, 215, 0)
                or  Color3.fromRGB(180, 180, 180)
            rankLbl.Font   = Enum.Font.GothamBold
            rankLbl.TextScaled = true
            rankLbl.Parent = rowBg

            local nameLbl  = Instance.new("TextLabel")
            nameLbl.Size   = UDim2.new(0.6, 0, 1, 0)
            nameLbl.Position = UDim2.new(0.12, 0, 0, 0)
            nameLbl.BackgroundTransparency = 1
            nameLbl.Text   = entry.Username
            nameLbl.TextColor3 = Color3.fromRGB(230, 230, 230)
            nameLbl.Font   = Enum.Font.Gotham
            nameLbl.TextScaled = true
            nameLbl.TextXAlignment = Enum.TextXAlignment.Left
            nameLbl.Parent = rowBg

            local valLbl   = Instance.new("TextLabel")
            valLbl.Size    = UDim2.new(0.28, 0, 1, 0)
            valLbl.Position = UDim2.new(0.72, 0, 0, 0)
            valLbl.BackgroundTransparency = 1
            valLbl.Text    = tostring(entry.Value)
            valLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
            valLbl.Font    = Enum.Font.GothamBold
            valLbl.TextScaled = true
            valLbl.Parent  = rowBg
        end

        -- Gold glow light
        local glow       = Instance.new("PointLight")
        glow.Brightness  = 2
        glow.Range       = 15
        glow.Color       = Color3.fromRGB(255, 200, 50)
        glow.Parent      = frame
    end

    for _, cfg in ipairs(GameConfig.LEADERBOARDS) do
        makeBoard(cfg)
    end
end

-- ─── Periodic Data Push to Clients ─────────────────────────────────────────
-- Broadcasts current board data every 60 s. Attempts to refresh from
-- GlobalLeaderboardManager before each broadcast so boards show live data.
function LeaderboardManager.startBroadcast()
    task.spawn(function()
        while true do
            -- Attempt live data refresh before broadcasting
            refreshFromGlobalLeaderboard()
            for boardName, entries in pairs(boardData) do
                lbUpdateRE:FireAllClients({ Board = boardName, Entries = entries })
            end
            task.wait(60)
        end
    end)
end

-- Register API into _G so LobbyManager (a sibling Script) can call us
_G["LeaderboardManager"] = LeaderboardManager

print("[LeaderboardManager] Initialized.")
