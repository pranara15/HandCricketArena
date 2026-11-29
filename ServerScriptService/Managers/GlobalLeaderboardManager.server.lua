--[[
    GlobalLeaderboardManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 7: Global Leaderboard & Hall of Fame System.

    WHY THIS MODULE EXISTS:
      Maintains real persistent global leaderboards using Roblox
      OrderedDataStore, and a permanent Hall of Fame DataStore
      that preserves top records across seasons.

    BOARDS:
      TopMMR, TopWins, TopWinStreak, TopRuns, TopWickets,
      ClubXP, ClubWins

    HALL OF FAME:
      SeasonChampion, HighestMMR, TopWinStreak, TopClub,
      TopRuns, TopWickets — persisted per SeasonId

    ARCHITECTURE:
      • One OrderedDataStore per board (separate namespaced stores)
      • Scores updated via updatePlayerScore() / updateClubScore()
      • Periodic reads (60s) refresh the cached leaderboard snapshots
      • Cached snapshots are broadcast to all clients every 60s
      • Hall of Fame stored in a standard DataStore (HCA_HallOfFame_v1)
      • HoF is written when SeasonManager fires SeasonReset

    PERFORMANCE:
      • No per-frame writes — updates only on match completion
      • Read cycle is 60s; does NOT block gameplay
      • All DataStore calls are wrapped in pcall

    HOW IT CONNECTS:
      ClubManager.awardMatchXP() ──> updateClubScore()
      CricketGameplayService (on match end) ──> updatePlayerScore()
      SeasonManager (on SeasonReset signal) ──> archiveHallOfFame()
      RemoteService GetGlobalLeaderboard ──> getBoard()
      RemoteService GetHallOfFame ──> getHallOfFame()

    Location in Studio: ServerScriptService > Managers > GlobalLeaderboardManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local DataStoreService  = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LB_CFG  = GameConfig.GLOBAL_LEADERBOARDS or {}
local HOF_CFG = GameConfig.HALL_OF_FAME or {}

-- ─── Remotes ──────────────────────────────────────────────────────────────────
local function getEvent(name: string): RemoteEvent
    local remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 20)
    local events = remotes:FindFirstChild("Events") or remotes:WaitForChild("Events", 10)
    local ev = events:FindFirstChild(name)
    if not ev then
        ev = events:WaitForChild(name, 3)
    end
    if not ev then
        ev = Instance.new("RemoteEvent")
        ev.Name = name
        ev.Parent = events
    end
    return ev :: RemoteEvent
end

local globalLbRE  = getEvent(Enums.RemoteEvent.GlobalLeaderboardUpdate or "GlobalLeaderboardUpdate")
local hofDataRE   = getEvent(Enums.RemoteEvent.HallOfFameData or "HallOfFameData")

-- ─── DataStore Initialization ─────────────────────────────────────────────────
-- Board OrderedDataStores (one per board)
local _boardStores: { [string]: OrderedDataStore } = {}
-- Hall of Fame standard DataStore
local _hofStore: DataStore? = nil
-- Cached board snapshots for fast reads
local _boardCache: { [string]: table } = {}
-- HoF cache
local _hofCache: { [string]: table } = {}

-- Initialize board stores
for _, boardCfg in ipairs(LB_CFG.BOARDS or {}) do
    local ok, ds = pcall(function()
        return DataStoreService:GetOrderedDataStore(boardCfg.DataStore)
    end)
    if ok and ds then
        _boardStores[boardCfg.Id] = ds :: OrderedDataStore
        _boardCache[boardCfg.Id]  = { Entries = {} }
        print(("[GlobalLeaderboardManager] Board ready: %s"):format(boardCfg.Id))
    else
        warn(("[GlobalLeaderboardManager] Could not open board DataStore: %s"):format(boardCfg.DataStore or boardCfg.Id))
        _boardCache[boardCfg.Id] = { Entries = {} }
    end
end

-- Initialize HoF store
local ok, hofDs = pcall(function()
    return DataStoreService:GetDataStore(HOF_CFG.DATASTORE_NAME or "HCA_HallOfFame_v1")
end)
if ok and hofDs then
    _hofStore = hofDs :: DataStore
    print("[GlobalLeaderboardManager] Hall of Fame DataStore ready.")
else
    warn("[GlobalLeaderboardManager] HoF DataStore unavailable.")
end

-- ─── Helpers ──────────────────────────────────────────────────────────────────

local function getBoardConfig(boardId: string): table?
    for _, cfg in ipairs(LB_CFG.BOARDS or {}) do
        if cfg.Id == boardId then return cfg end
    end
    return nil
end

-- Read top N entries from an ordered DataStore
local function readTopEntries(boardId: string, limit: number): table
    local ds = _boardStores[boardId]
    if not ds then return {} end

    local ok, pages = pcall(function()
        return ds:GetSortedAsync(false, limit) -- descending
    end)
    if not ok or not pages then return {} end

    local entries = {}
    local ok2, pageData = pcall(function() return pages:GetCurrentPage() end)
    if ok2 and pageData then
        for rank, item in ipairs(pageData) do
            local uid = tonumber(item.key)
            local score = item.value
            local displayName = tostring(uid)
            -- Try to resolve display name from online players first
            if uid then
                local p = Players:GetPlayerByUserId(uid)
                if p then displayName = p.DisplayName end
                -- For offline players we'd need UserService but that's rate-limited
                -- Just show UserId for now; clients can resolve via GetPlayerByUserId
            end
            entries[rank] = {
                Rank    = rank,
                UserId  = uid,
                Name    = displayName,
                Value   = score,
            }
        end
    end
    return entries
end

-- Refresh a single board's cache
local function refreshBoard(boardId: string)
    local limit = LB_CFG.TOP_ENTRIES or 10
    local entries = readTopEntries(boardId, limit)
    local cfg = getBoardConfig(boardId)
    _boardCache[boardId] = {
        BoardId = boardId,
        Name    = cfg and cfg.Name or boardId,
        Icon    = cfg and cfg.Icon or "🏆",
        Unit    = cfg and cfg.Unit or "",
        Entries = entries,
        Updated = os.time(),
    }
end

-- ─── Public API ───────────────────────────────────────────────────────────────
local GlobalLeaderboardManager = {}

--- Update a player's score on one or more boards after a match.
---@param player Player
---@param stats table  { MMR, Wins, WinStreak, Runs, Wickets }
function GlobalLeaderboardManager.updatePlayerScore(player: Player, stats: table)
    local userId = player.UserId

    -- Map stat fields to board IDs
    local scoreMap = {
        TopMMR       = stats.MMR       or 0,
        TopWins      = stats.Wins      or 0,
        TopWinStreak = stats.WinStreak or 0,
        TopRuns      = stats.Runs      or 0,
        TopWickets   = stats.Wickets   or 0,
    }

    for boardId, score in pairs(scoreMap) do
        local ds = _boardStores[boardId]
        if ds and score > 0 then
            task.spawn(function()
                pcall(function()
                    ds:SetAsync(tostring(userId), score)
                end)
            end)
        end
    end
end

--- Update club scores on leaderboard boards.
---@param clubId string
---@param clubName string
---@param totalXP number
---@param totalWins number
function GlobalLeaderboardManager.updateClubScore(clubId: string, clubName: string, totalXP: number, totalWins: number)
    local scoreMap = {
        ClubXP   = totalXP,
        ClubWins = totalWins,
    }
    for boardId, score in pairs(scoreMap) do
        local ds = _boardStores[boardId]
        if ds then
            task.spawn(function()
                pcall(function()
                    ds:SetAsync(clubId, score)
                end)
            end)
        end
    end
end

--- Get cached board data. Returns { BoardId, Name, Icon, Unit, Entries }.
---@param boardId string
---@return table
function GlobalLeaderboardManager.getBoard(boardId: string): table
    return _boardCache[boardId] or { BoardId = boardId, Entries = {} }
end

--- Get all board snapshots (for client initial load).
---@return table
function GlobalLeaderboardManager.getAllBoards(): table
    local result = {}
    for boardId, data in pairs(_boardCache) do
        result[boardId] = data
    end
    return result
end

--- Get Hall of Fame records.
---@param seasonId string?  If nil, returns current season
---@return table
function GlobalLeaderboardManager.getHallOfFame(seasonId: string?): table
    local sid = seasonId or (GameConfig.SEASONS and GameConfig.SEASONS.CURRENT_SEASON_ID) or "S1"
    return _hofCache[sid] or {}
end

--- Archive current season to Hall of Fame.
--- Called when SeasonManager fires SeasonReset.
function GlobalLeaderboardManager.archiveHallOfFame()
    local seasonId = (GameConfig.SEASONS and GameConfig.SEASONS.CURRENT_SEASON_ID) or "S1"
    print(("[GlobalLeaderboardManager] Archiving Hall of Fame for season: %s"):format(seasonId))

    local hofRecord = {}

    for _, boardId in ipairs({"TopMMR","TopWins","TopWinStreak","TopRuns","TopWickets","ClubXP"}) do
        local cached = _boardCache[boardId]
        if cached and cached.Entries and #cached.Entries > 0 then
            hofRecord[boardId] = cached.Entries[1] -- Top 1 per category for HoF
        end
    end

    _hofCache[seasonId] = hofRecord

    if _hofStore then
        task.spawn(function()
            pcall(function()
                _hofStore:SetAsync("HoF_" .. seasonId, hofRecord)
            end)
        end)
    end

    -- Broadcast to all clients
    hofDataRE:FireAllClients({ SeasonId = seasonId, Records = hofRecord })
    print(("[GlobalLeaderboardManager] Hall of Fame archived for season %s."):format(seasonId))
end

--- Load Hall of Fame from DataStore for a given season.
---@param seasonId string
function GlobalLeaderboardManager.loadHallOfFame(seasonId: string)
    if not _hofStore then return end
    task.spawn(function()
        local ok, data = pcall(function()
            return _hofStore:GetAsync("HoF_" .. seasonId)
        end)
        if ok and type(data) == "table" then
            _hofCache[seasonId] = data
            print(("[GlobalLeaderboardManager] Loaded HoF for season %s."):format(seasonId))
        end
    end)
end

-- ─── Periodic Refresh & Broadcast ─────────────────────────────────────────────

task.spawn(function()
    -- Initial delay to let DataStore init and players join
    task.wait(15)

    while true do
        -- Refresh all boards sequentially (avoid rate limit bursts)
        for _, boardCfg in ipairs(LB_CFG.BOARDS or {}) do
            task.spawn(function()
                local ok, err = pcall(function() refreshBoard(boardCfg.Id) end)
                if not ok then
                    warn(("[GlobalLeaderboardManager] Failed to refresh board %s: %s"):format(boardCfg.Id, tostring(err)))
                end
            end)
            task.wait(1) -- Stagger requests to avoid DataStore rate limits
        end

        -- Broadcast updated snapshots to all clients
        globalLbRE:FireAllClients(GlobalLeaderboardManager.getAllBoards())

        task.wait(math.max(LB_CFG.BROADCAST_INTERVAL or 60, 30))
    end
end)

-- ─── Season Reset Hook ────────────────────────────────────────────────────────

SignalBus:Connect(Enums.Signal.SeasonReset, function()
    GlobalLeaderboardManager.archiveHallOfFame()
end)

-- ─── Player Added: Push HoF data ──────────────────────────────────────────────

Players.PlayerAdded:Connect(function(player: Player)
    task.delay(6, function()
        if not player.Parent then return end
        local seasonId = (GameConfig.SEASONS and GameConfig.SEASONS.CURRENT_SEASON_ID) or "S1"
        local hof = _hofCache[seasonId]
        if hof then
            hofDataRE:FireClient(player, { SeasonId = seasonId, Records = hof })
        end
        -- Also push leaderboard boards
        globalLbRE:FireClient(player, GlobalLeaderboardManager.getAllBoards())
    end)
end)

-- Load HoF for current season at startup
task.spawn(function()
    task.wait(5)
    local seasonId = (GameConfig.SEASONS and GameConfig.SEASONS.CURRENT_SEASON_ID) or "S1"
    GlobalLeaderboardManager.loadHallOfFame(seasonId)
end)

-- ─── Self Register ───────────────────────────────────────────────────────────
_G.GlobalLeaderboardManager = GlobalLeaderboardManager

print("[GlobalLeaderboardManager] Online. Global leaderboard & Hall of Fame system ready.")
