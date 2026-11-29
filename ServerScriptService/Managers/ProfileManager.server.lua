--[[
    ProfileManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4 + Phase 5: Master player profile orchestrator.

    RESPONSIBILITIES:
      • Maintains in-memory profile session cache (_cache[userId])
      • Generates default template for new players
      • Integrates with DataManager for load/save
      • Auto-saves cached profiles every 5 minutes & on server shutdown
      • Fires RemoteEvent ProfileUpdated to sync state to client

    Location in Studio: ServerScriptService > Managers > ProfileManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local GameConfig  = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local TableUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("TableUtil"))

local ProfileManager = {}

local _cache: { [number]: table } = {} -- userId -> profile table
local _autoSaveThread: thread? = nil

-- ─── Default Profile Factory ──────────────────────────────────────────────────

local function createDefaultProfile(player: Player): table
    return {
        DataVersion            = 1,
        UserId                 = player.UserId,
        DisplayName            = player.DisplayName,
        Username               = player.Name,
        Level                  = 1,
        Experience             = 0,
        Coins                  = 150, -- Starting bonus
        TotalMatches           = 0,
        Wins                   = 0,
        Losses                 = 0,
        Draws                  = 0,
        WinRate                = 0,
        HighestScore           = 0,
        HighestChase           = 0,
        BestDefense            = 0,
        LongestWinStreak       = 0,
        CurrentWinStreak       = 0,
        TotalRuns              = 0,
        TotalWickets           = 0,
        TotalBallsPlayed       = 0,
        Achievements           = {},
        DailyReward            = { LastClaimTimestamp = 0, CurrentStreak = 0, ClaimedToday = false },
        DailyMissions          = {},
        WeeklyMissions         = {},
        LastMissionResetDay    = 0,
        LastMissionResetWeek   = 0,
        OwnedCosmetics         = {
            ["bat_classic_willow"] = true,
            ["ball_red_classic"]   = true,
            ["title_rookie_star"]  = true,
        },
        EquippedCosmetics      = {
            ["CricketBat"]  = "bat_classic_willow",
            ["BallSkin"]    = "ball_red_classic",
            ["Title"]       = "title_rookie_star",
            ["Nameplate"]   = "",
            ["LobbyEffect"] = "",
        },
        OwnedTitles            = { ["title_rookie_star"] = true },
        EquippedTitle          = "title_rookie_star",
        OwnedNameplates        = {},
        EquippedNameplate      = "",
        FavoriteCosmetics      = {},
        ExpansionData          = {},

        -- ── Phase 5: Ranked & Season ─────────────────────────────────────────────
        RankedData = {
            MMR                    = 1000,
            RankTier               = "Bronze",
            Division               = 3,
            PlacementMatchesPlayed = 0,
            PlacementWins          = 0,
            PlacementLosses        = 0,
            PlacementComplete      = false,
            RankedWins             = 0,
            RankedLosses           = 0,
            CurrentWinStreak       = 0,
            LongestRankedWinStreak = 0,
            PeakMMR                = 1000,
            PeakRank               = "Bronze",
        },
        SeasonData = {
            SeasonId           = "",   -- populated by SeasonManager on first match
            SeasonMMR          = 1000,
            SeasonWins         = 0,
            SeasonLosses       = 0,
            SeasonPeakRank     = "Bronze",
            SeasonMatches      = 0,
            PlacementComplete  = false,
        },
        TeamStats = {
            Team2v2Wins   = 0,
            Team2v2Losses = 0,
            Team3v3Wins   = 0,
            Team3v3Losses = 0,
            TeamMVPCount  = 0,
        },

        -- ── Phase 6: Monetization ─────────────────────────────────────────────
        MonetizationData = {
            IsVIP              = false,  -- VIP Arena Pass owner
            HasCoinBoost       = false,  -- Coin Booster gamepass owner
            HasXPBoost         = false,  -- XP Booster gamepass owner
            TotalRobuxSpent    = 0,      -- Informational total; never used for gameplay gating
            ProcessedReceipts  = {},     -- Session-level idempotency: purchaseId (string) → true
        },

        -- ── Phase 6: Lucky Spin & Cooldown ────────────────────────────────────
        SpinData = {
            LastFreeSpinTimestamp = 0,
            TotalSpins            = 0,
            SpinTokens            = 0,
        },

        -- ── Phase 7: Social / Club / Events ───────────────────────────────────
        ClubId = "",   -- Empty string = not in any club. Populated by ClubManager on join.
        -- EventProgress is managed entirely by EventManager's own DataStore.
        -- No per-event progress is stored in the player profile — only the ClubId reference.
    }
end

-- ─── Data Reconciliation ──────────────────────────────────────────────────────
-- Ensures missing fields in legacy profiles are filled with default values.
local function reconcileProfile(data: table, default: table): table
    for k, v in pairs(default) do
        if data[k] == nil then
            data[k] = type(v) == "table" and TableUtil.deepCopy(v) or v
        end
    end
    return data
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function ProfileManager.loadProfile(player: Player): table
    local userId = player.UserId
    local default = createDefaultProfile(player)

    local dataMgr = _G.DataManager
    if dataMgr then
        local ok, loadedData = dataMgr.loadData(userId)
        if ok and loadedData then
            _cache[userId] = reconcileProfile(loadedData, default)
        else
            _cache[userId] = default
        end
    else
        _cache[userId] = default
    end

    -- Update username / display name in profile
    _cache[userId].DisplayName = player.DisplayName
    _cache[userId].Username    = player.Name

    print(("[ProfileManager] Profile active for %s (%d) | Level: %d | Coins: %d"):format(
        player.Name, userId, _cache[userId].Level, _cache[userId].Coins))

    ProfileManager.pushProfileToClient(player)

    task.delay(0.5, function()
        local cam = _G.CosmeticApplierManager
        if cam and player.Parent then
            cam.applyCosmetics(player)
        end
    end)

    return _cache[userId]
end

function ProfileManager.saveProfile(player: Player): boolean
    local userId = player.UserId
    local profile = _cache[userId]
    if not profile then return false end

    local dataMgr = _G.DataManager
    if dataMgr then
        return dataMgr.saveData(userId, profile)
    end
    return true
end

function ProfileManager.unloadProfile(player: Player)
    local userId = player.UserId
    if _cache[userId] then
        ProfileManager.saveProfile(player)
        _cache[userId] = nil
        print(("[ProfileManager] Unloaded profile for %s (%d)"):format(player.Name, userId))
    end
end

function ProfileManager.getProfile(player: Player): table?
    return _cache[player.UserId]
end

function ProfileManager.getProfileByUserId(userId: number): table?
    return _cache[userId]
end

function ProfileManager.pushProfileToClient(player: Player)
    local profile = _cache[player.UserId]
    if not profile then return end

    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if not remotes then return end
    local events = remotes:FindFirstChild("Events")
    if not events then return end
    local re = events:FindFirstChild(Enums.RemoteEvent.ProfileUpdated) :: RemoteEvent?

    if re then
        re:FireClient(player, profile)
    end
end

-- ─── Auto-Save Loop & Shutdown Guard ──────────────────────────────────────────

function ProfileManager.startAutoSave()
    if _autoSaveThread then return end
    _autoSaveThread = task.spawn(function()
        while true do
            task.wait(300) -- Auto-save every 5 mins
            print("[ProfileManager] Running periodic auto-save for all online players...")
            for _, player in ipairs(Players:GetPlayers()) do
                ProfileManager.saveProfile(player)
            end
        end
    end)
end

-- Save all on server shutdown
game:BindToClose(function()
    print("[ProfileManager] Server shutting down! Saving all active player profiles...")
    for _, player in ipairs(Players:GetPlayers()) do
        ProfileManager.saveProfile(player)
    end
    task.wait(1)
end)

-- Self-register into _G
_G["ProfileManager"] = ProfileManager

print("[ProfileManager] Initialized.")
return ProfileManager
