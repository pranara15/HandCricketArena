--[[
    SeasonManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 5: Ranked Season Management for Hand Cricket Arena.

    WHY THIS MODULE EXISTS:
      Tracks the current competitive season, detects season end,
      and orchestrates the season reset flow which preserves career
      stats/cosmetics/achievements while soft-resetting ranked data.

    WHAT IS PRESERVED on season reset:
      ✓ Career TotalMatches, Wins, Losses, Runs, Wickets
      ✓ Cosmetics (owned & equipped)
      ✓ Achievements
      ✓ Inventory
      ✓ Daily/Weekly missions
      ✓ Coins, XP, Level
      ✓ Career PeakMMR, PeakRank

    WHAT IS RESET on season reset:
      ✗ SeasonData.SeasonMMR (soft-reset via blend)
      ✗ SeasonData.SeasonWins / SeasonLosses / SeasonMatches
      ✗ SeasonData.SeasonPeakRank
      ✗ SeasonData.PlacementComplete
      ✗ RankedData.PlacementComplete (if SEASON_PLACEMENTS = true)

    Location in Studio: ServerScriptService > Managers > SeasonManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

-- ─── Remotes ──────────────────────────────────────────────────────────────────
local Remotes       = ReplicatedStorage:WaitForChild("Remotes", 20)
local Events        = Remotes:WaitForChild("Events", 10)
local seasonDataRE  = Events:WaitForChild((Enums.RemoteEvent and Enums.RemoteEvent.SeasonData) or "SeasonData", 10) :: RemoteEvent
local notifyRE      = Events:WaitForChild((Enums.RemoteEvent and Enums.RemoteEvent.NotificationPush) or "NotificationPush", 10) :: RemoteEvent

local SEASONS_CFG = GameConfig.SEASONS or {
    CURRENT_SEASON_ID = "S1",
    SEASON_RESET_BLEND = 0.25,
    SEASON_PLACEMENTS = true,
    SEASON_PLACEMENT_COUNT = 5,
}
local RANKED_CFG  = GameConfig.RANKED or {
    DEFAULT_MMR = 1000,
    PLACEMENT_MATCH_COUNT = 5,
}

-- ─── Public API ───────────────────────────────────────────────────────────────
local SeasonManager = {}

-- ─── Internal: Default season data ───────────────────────────────────────────

local function defaultSeasonData(): table
    return {
        SeasonId           = SEASONS_CFG.CURRENT_SEASON_ID,
        SeasonMMR          = RANKED_CFG.DEFAULT_MMR,
        SeasonWins         = 0,
        SeasonLosses       = 0,
        SeasonPeakRank     = "Bronze",
        SeasonMatches      = 0,
        PlacementComplete  = false,
    }
end

--- Get the current season configuration record.
---@return table
function SeasonManager.getCurrentSeason(): table
    return {
        SeasonId      = SEASONS_CFG.CURRENT_SEASON_ID,
        DurationDays  = SEASONS_CFG.SEASON_DURATION_DAYS,
        StartTimestamp = 0,  -- Placeholder: set via admin tool or config
        Status        = "Active",
    }
end

--- Get a player's season data, initializing defaults if missing or stale.
---@param player Player
---@return table seasonData
function SeasonManager.getPlayerSeasonData(player: Player): table
    local pm = _G.ProfileManager
    if not pm then return defaultSeasonData() end

    local profile = pm.getProfile(player)
    if not profile then return defaultSeasonData() end

    if not profile.SeasonData then
        profile.SeasonData = defaultSeasonData()
    end

    -- If season has changed, reset season data for this player
    if profile.SeasonData.SeasonId ~= SEASONS_CFG.CURRENT_SEASON_ID then
        print(("[SeasonManager] Stale season for %s — resetting season data."):format(player.Name))
        SeasonManager.resetPlayerSeasonData(player)
    end

    return profile.SeasonData
end

--- Push season data to the client (for season info panel, HUD display).
---@param player Player
function SeasonManager.pushSeasonDataToClient(player: Player)
    if not player.Parent then return end

    local sd = SeasonManager.getPlayerSeasonData(player)
    local season = SeasonManager.getCurrentSeason()

    seasonDataRE:FireClient(player, {
        SeasonId           = season.SeasonId,
        SeasonStatus       = season.Status,
        PlayerSeasonMMR    = sd.SeasonMMR,
        PlayerSeasonWins   = sd.SeasonWins,
        PlayerSeasonLosses = sd.SeasonLosses,
        PlayerSeasonPeakRank = sd.SeasonPeakRank,
        PlayerSeasonMatches = sd.SeasonMatches,
        PlacementComplete  = sd.PlacementComplete,
    })
end

--- Reset a single player's season data (called on season end or stale detection).
--- Preserves career stats. Uses RankedManager for the MMR soft-reset.
---@param player Player
function SeasonManager.resetPlayerSeasonData(player: Player)
    local pm = _G.ProfileManager
    if not pm then return end

    local profile = pm.getProfile(player)
    if not profile then return end

    -- Soft-reset MMR via RankedManager
    local rm = _G.RankedManager
    if rm then
        rm.applySeasonReset(player)
    end

    -- Reset season data
    profile.SeasonData = defaultSeasonData()

    print(("[SeasonManager] Season data reset for %s → New season: %s"):format(
        player.Name, SEASONS_CFG.CURRENT_SEASON_ID))
end

--- End the current season and reset all online players.
--- In a live game, this would also reset DataStore entries for offline players
--- (handled via a batch job outside this manager's scope for now).
function SeasonManager.endSeason()
    print(("[SeasonManager] Season '%s' ending. Processing all online players..."):format(
        SEASONS_CFG.CURRENT_SEASON_ID))

    for _, player in ipairs(Players:GetPlayers()) do
        task.spawn(function()
            SeasonManager.resetPlayerSeasonData(player)
            SeasonManager.pushSeasonDataToClient(player)

            notifyRE:FireClient(player, {
                Title = "🏆 Season Ended!",
                Body  = "Season " .. SEASONS_CFG.CURRENT_SEASON_ID .. " has concluded. Ranked resets for Season " .. SEASONS_CFG.CURRENT_SEASON_ID .. "!",
                Icon  = "🏆",
                Color = Color3.fromRGB(255, 215, 0),
            })
        end)
    end

    SignalBus:Fire(Enums.Signal.SeasonReset)
    print(("[SeasonManager] Season reset complete for all online players."))
end

--- Initialize season data for a newly joined player.
--- Called by LobbyManager/ProfileManager after profile is loaded.
---@param player Player
function SeasonManager.initializePlayer(player: Player)
    -- This ensures stale season data is caught at login
    local _ = SeasonManager.getPlayerSeasonData(player)
    SeasonManager.pushSeasonDataToClient(player)
end

-- ─── Player Lifecycle ─────────────────────────────────────────────────────────
Players.PlayerAdded:Connect(function(player: Player)
    -- Delay slightly to allow ProfileManager to load profile first
    task.delay(3, function()
        if player.Parent then
            SeasonManager.initializePlayer(player)
        end
    end)
end)

-- ─── Self Register ───────────────────────────────────────────────────────────
_G.SeasonManager = SeasonManager

print("[SeasonManager] Online. Season tracking ready. Current season:", SEASONS_CFG.CURRENT_SEASON_ID)
