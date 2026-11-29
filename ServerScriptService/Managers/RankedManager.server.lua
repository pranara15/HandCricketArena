--[[
    RankedManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 5: Server-Authoritative MMR, Rank Tiers, Placements, Seasons.

    WHY THIS MODULE EXISTS:
      All ranked data (MMR, rank tier, placement progress) is computed
      exclusively on the server. Clients NEVER self-compute rank or MMR.
      This manager reads/writes from ProfileManager's RankedData field
      and fires RankUpdate RemoteEvent to notify the relevant client.

    RESPONSIBILITIES:
      • getPlayerMMR(player)          — read current MMR
      • getPlayerRankTier(player)     — compute tier from MMR
      • getPlacementStatus(player)    — placement progress
      • processRankedResult(p1, p2, winner) — update MMR, check promos
      • updateSeasonData(player, ...)  — track per-season stats
      • getRankDisplayData(player)    — full rank info for client sync

    SECURITY:
      No client-callable functions. All changes are server-initiated.
      RemoteEvent fires are outbound only (Server → Client).

    Location in Studio: ServerScriptService > Managers > RankedManager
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
local Remotes    = ReplicatedStorage:WaitForChild("Remotes", 20)
local Events     = Remotes:WaitForChild("Events", 10)
local rankUpdateRE = Events:WaitForChild((Enums.RemoteEvent and Enums.RemoteEvent.RankUpdate) or "RankUpdate", 10) :: RemoteEvent
local notifyRE     = Events:WaitForChild((Enums.RemoteEvent and Enums.RemoteEvent.NotificationPush) or "NotificationPush", 10) :: RemoteEvent

local RANKED_CFG  = GameConfig.RANKED or {
    DEFAULT_MMR = 1000,
    WIN_MMR_GAIN = 25,
    LOSS_MMR_LOSS = 20,
    PLACEMENT_MATCH_COUNT = 5,
    MIN_MMR = 100,
    MAX_MMR = 9999,
}
local RANK_TIERS  = GameConfig.RANK_TIERS or {
    { Tier = "Champion", MinMMR = 2800, Icon = "👑", Color = Color3.fromRGB(255, 215, 0),   Divisions = 0 },
    { Tier = "Master",   MinMMR = 2200, Icon = "💎", Color = Color3.fromRGB(120, 220, 255), Divisions = 0 },
    { Tier = "Diamond",  MinMMR = 1800, Icon = "🔷", Color = Color3.fromRGB(90, 190, 255),  Divisions = 3 },
    { Tier = "Platinum", MinMMR = 1400, Icon = "🥈", Color = Color3.fromRGB(180, 230, 210), Divisions = 3 },
    { Tier = "Gold",     MinMMR = 1100, Icon = "🥇", Color = Color3.fromRGB(255, 200, 50),  Divisions = 3 },
    { Tier = "Silver",   MinMMR = 800,  Icon = "⚪", Color = Color3.fromRGB(200, 200, 200), Divisions = 3 },
    { Tier = "Bronze",   MinMMR = 0,    Icon = "🟤", Color = Color3.fromRGB(180, 120, 60),  Divisions = 3 },
}
local SEASONS_CFG = GameConfig.SEASONS or {
    CURRENT_SEASON_ID = "S1",
    SEASON_RESET_BLEND = 0.25,
    SEASON_PLACEMENTS = true,
}

-- ─── Helpers ──────────────────────────────────────────────────────────────────

local function getProfile(player: Player): table?
    local pm = _G.ProfileManager
    if pm then return pm.getProfile(player) end
    return nil
end

--- Compute rank tier and division from a given MMR value.
--- Returns tierName (string), division (number, 0 = no divisions).
local function computeRankFromMMR(mmr: number): (string, number)
    local tier = "Bronze"
    local division = 1
    for _, tierDef in ipairs(RANK_TIERS) do
        if mmr >= tierDef.MinMMR then
            tier = tierDef.Tier
            if tierDef.Divisions > 0 then
                -- Compute division within tier: find next tier threshold
                local nextMinMMR = math.huge
                for _, t2 in ipairs(RANK_TIERS) do
                    if t2.MinMMR > tierDef.MinMMR then
                        nextMinMMR = math.min(nextMinMMR, t2.MinMMR)
                    end
                end
                local range = nextMinMMR - tierDef.MinMMR
                local progress = math.clamp(mmr - tierDef.MinMMR, 0, range)
                local divRange = range / tierDef.Divisions
                -- Division I = highest, III = lowest
                division = math.max(1, tierDef.Divisions - math.floor(progress / divRange))
            else
                division = 0
            end
            break
        end
    end
    return tier, division
end

--- Clamp MMR to configured bounds.
local function clampMMR(mmr: number): number
    return math.clamp(mmr, RANKED_CFG.MIN_MMR, RANKED_CFG.MAX_MMR)
end

-- ─── Public API ───────────────────────────────────────────────────────────────
local RankedManager = {}

--- Get a player's current MMR. Returns default MMR if profile not loaded.
---@param player Player
---@return number
function RankedManager.getPlayerMMR(player: Player): number
    local profile = getProfile(player)
    if not profile or not profile.RankedData then
        return RANKED_CFG.DEFAULT_MMR
    end
    return profile.RankedData.MMR or RANKED_CFG.DEFAULT_MMR
end

--- Get full rank display data for a player.
---@param player Player
---@return table { MMR, RankTier, Division, IsInPlacements, PlacementsRemaining, PlacementWins, PlacementLosses }
function RankedManager.getRankDisplayData(player: Player): table
    local profile = getProfile(player)
    if not profile or not profile.RankedData then
        return {
            MMR                 = RANKED_CFG.DEFAULT_MMR,
            RankTier            = "Bronze",
            Division            = 3,
            IsInPlacements      = true,
            PlacementsRemaining = RANKED_CFG.PLACEMENT_MATCH_COUNT,
            PlacementWins       = 0,
            PlacementLosses     = 0,
        }
    end
    local rd = profile.RankedData
    local tier, div = computeRankFromMMR(rd.MMR)
    return {
        MMR                 = rd.MMR,
        RankTier            = tier,
        Division            = div,
        IsInPlacements      = not rd.PlacementComplete,
        PlacementsRemaining = math.max(0, RANKED_CFG.PLACEMENT_MATCH_COUNT - (rd.PlacementMatchesPlayed or 0)),
        PlacementWins       = rd.PlacementWins or 0,
        PlacementLosses     = rd.PlacementLosses or 0,
        RankedWins          = rd.RankedWins or 0,
        RankedLosses        = rd.RankedLosses or 0,
        PeakMMR             = rd.PeakMMR or RANKED_CFG.DEFAULT_MMR,
        PeakRank            = rd.PeakRank or "Bronze",
    }
end

--- Get a player's current rank tier name (e.g. "Gold").
---@param player Player
---@return string tierName, number division
function RankedManager.getPlayerRankTier(player: Player): (string, number)
    local mmr = RankedManager.getPlayerMMR(player)
    return computeRankFromMMR(mmr)
end

--- Check if player is still in placement matches.
---@param player Player
---@return boolean
function RankedManager.isInPlacements(player: Player): boolean
    local profile = getProfile(player)
    if not profile or not profile.RankedData then return true end
    return not profile.RankedData.PlacementComplete
end

--- Process the result of a completed Ranked 1v1 match.
--- Updates MMR, placements, rank tier. Fires RankUpdate to both clients.
--- ONLY call this for RANKED_1V1 matches — never for team or practice.
---@param winner Player
---@param loser Player
function RankedManager.processRankedResult(winner: Player, loser: Player)
    if not winner or not loser then return end

    local winnerProfile = getProfile(winner)
    local loserProfile  = getProfile(loser)

    if not winnerProfile or not loserProfile then
        warn("[RankedManager] Could not load profiles for ranked result processing.")
        return
    end

    -- Ensure RankedData fields exist (reconcile handles new fields, but guard here too)
    local function ensureRD(profile)
        if not profile.RankedData then
            profile.RankedData = {
                MMR = RANKED_CFG.DEFAULT_MMR,
                PlacementMatchesPlayed = 0,
                PlacementWins = 0,
                PlacementLosses = 0,
                PlacementComplete = false,
                RankedWins = 0,
                RankedLosses = 0,
                PeakMMR = RANKED_CFG.DEFAULT_MMR,
                PeakRank = "Bronze",
            }
        end
    end
    ensureRD(winnerProfile)
    ensureRD(loserProfile)

    local wrd = winnerProfile.RankedData
    local lrd = loserProfile.RankedData

    local oldWinnerMMR = wrd.MMR
    local oldLoserMMR  = lrd.MMR
    local oldWinnerTier, oldWinnerDiv = computeRankFromMMR(oldWinnerMMR)
    local oldLoserTier,  oldLoserDiv  = computeRankFromMMR(oldLoserMMR)

    -- ── Calculate MMR delta ────────────────────────────────────────────────────
    -- K-factor based on placement status
    local winGain  = RANKED_CFG.WIN_MMR_GAIN
    local lossLose = RANKED_CFG.LOSS_MMR_LOSS

    -- Apply MMR changes
    wrd.MMR = clampMMR(wrd.MMR + winGain)
    lrd.MMR = clampMMR(lrd.MMR - lossLose)

    -- ── Update peak MMR ────────────────────────────────────────────────────────
    if wrd.MMR > (wrd.PeakMMR or 0) then
        wrd.PeakMMR = wrd.MMR
    end

    -- ── Update placement progress ──────────────────────────────────────────────
    for _, pair in ipairs({ {wrd, true}, {lrd, false} }) do
        local rd, isWin = pair[1], pair[2]
        if not rd.PlacementComplete then
            rd.PlacementMatchesPlayed = (rd.PlacementMatchesPlayed or 0) + 1
            if isWin then
                rd.PlacementWins = (rd.PlacementWins or 0) + 1
            else
                rd.PlacementLosses = (rd.PlacementLosses or 0) + 1
            end
            if rd.PlacementMatchesPlayed >= RANKED_CFG.PLACEMENT_MATCH_COUNT then
                rd.PlacementComplete = true
                print(("[RankedManager] Placement complete! MMR: %d"):format(rd.MMR))
            end
        else
            -- Post-placement: update W/L records
            if isWin then
                rd.RankedWins = (rd.RankedWins or 0) + 1
            else
                rd.RankedLosses = (rd.RankedLosses or 0) + 1
            end
        end
    end

    -- ── Compute new tiers ─────────────────────────────────────────────────────
    local newWinnerTier, newWinnerDiv = computeRankFromMMR(wrd.MMR)
    local newLoserTier,  newLoserDiv  = computeRankFromMMR(lrd.MMR)

    -- Update peak rank
    local function tierOrder(t)
        local order = {Bronze=1,Silver=2,Gold=3,Platinum=4,Diamond=5,Master=6,Champion=7}
        return order[t] or 1
    end
    if tierOrder(newWinnerTier) > tierOrder(wrd.PeakRank or "Bronze") then
        wrd.PeakRank = newWinnerTier
    end

    -- ── Update season data ─────────────────────────────────────────────────────
    RankedManager.updateSeasonData(winner, true,  winGain,   newWinnerTier)
    RankedManager.updateSeasonData(loser,  false, -lossLose, newLoserTier)

    -- ── Fire rank update to clients ───────────────────────────────────────────
    local function fireRankUpdate(player, oldMMR, newMMR, oldTier, newTier, isWinner)
        if not player.Parent then return end
        local promoted  = (tierOrder(newTier) > tierOrder(oldTier))
        local demoted   = (tierOrder(newTier) < tierOrder(oldTier))
        local promotion = promoted and "RANK UP!" or (demoted and "RANK DOWN!" or nil)

        rankUpdateRE:FireClient(player, {
            IsWinner    = isWinner,
            OldMMR      = oldMMR,
            NewMMR      = newMMR,
            MMRChange   = newMMR - oldMMR,
            OldRank     = oldTier,
            NewRank     = newTier,
            Promotion   = promotion,
            IsPlacement = not (isWinner and wrd.PlacementComplete or not isWinner and lrd.PlacementComplete),
        })

        if promotion then
            SignalBus:Fire(Enums.Signal.RankChanged, player, oldTier, newTier, promoted)
            notifyRE:FireClient(player, {
                Title = promoted and "🎉 RANK UP!" or "📉 Rank Down",
                Body  = (promoted and "You've been promoted to " or "You've been demoted to ") .. newTier .. "!",
                Icon  = promoted and "🏆" or "📉",
                Color = promoted and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(180, 80, 80),
            })
        end
    end

    fireRankUpdate(winner, oldWinnerMMR, wrd.MMR, oldWinnerTier, newWinnerTier, true)
    fireRankUpdate(loser,  oldLoserMMR,  lrd.MMR, oldLoserTier,  newLoserTier,  false)

    -- ── Persist profiles ──────────────────────────────────────────────────────
    local pm = _G.ProfileManager
    if pm then
        pm.pushProfileToClient(winner)
        pm.pushProfileToClient(loser)
    end

    print(("[RankedManager] Result processed | Winner: %s +%d MMR (%d→%d, %s) | Loser: %s -%d MMR (%d→%d, %s)"):format(
        winner.Name, winGain, oldWinnerMMR, wrd.MMR, newWinnerTier,
        loser.Name, lossLose, oldLoserMMR, lrd.MMR, newLoserTier))
end

--- Update a player's season stats after a ranked match.
--- Called internally by processRankedResult.
---@param player Player
---@param isWinner boolean
---@param mmrDelta number (positive or negative)
---@param newRankTier string
function RankedManager.updateSeasonData(player: Player, isWinner: boolean, mmrDelta: number, newRankTier: string)
    local profile = getProfile(player)
    if not profile then return end

    if not profile.SeasonData then
        profile.SeasonData = {
            SeasonId           = SEASONS_CFG.CURRENT_SEASON_ID,
            SeasonMMR          = RANKED_CFG.DEFAULT_MMR,
            SeasonWins         = 0,
            SeasonLosses       = 0,
            SeasonPeakRank     = "Bronze",
            SeasonMatches      = 0,
            PlacementComplete  = false,
        }
    end

    local sd = profile.SeasonData

    -- Reset if season changed
    if sd.SeasonId ~= SEASONS_CFG.CURRENT_SEASON_ID then
        sd.SeasonId       = SEASONS_CFG.CURRENT_SEASON_ID
        sd.SeasonMMR      = profile.RankedData and profile.RankedData.MMR or RANKED_CFG.DEFAULT_MMR
        sd.SeasonWins     = 0
        sd.SeasonLosses   = 0
        sd.SeasonPeakRank = "Bronze"
        sd.SeasonMatches  = 0
        sd.PlacementComplete = false
    end

    sd.SeasonMMR     = clampMMR((sd.SeasonMMR or RANKED_CFG.DEFAULT_MMR) + mmrDelta)
    sd.SeasonMatches = (sd.SeasonMatches or 0) + 1

    if isWinner then
        sd.SeasonWins = (sd.SeasonWins or 0) + 1
    else
        sd.SeasonLosses = (sd.SeasonLosses or 0) + 1
    end

    -- Update season peak rank
    local function tierOrder(t)
        local order = {Bronze=1,Silver=2,Gold=3,Platinum=4,Diamond=5,Master=6,Champion=7}
        return order[t] or 1
    end
    if tierOrder(newRankTier) > tierOrder(sd.SeasonPeakRank or "Bronze") then
        sd.SeasonPeakRank = newRankTier
    end
end

--- Get queue-relevant MMR for a player (used by MatchmakingService for search tolerance).
---@param player Player
---@return number mmr
function RankedManager.getQueueMMR(player: Player): number
    return RankedManager.getPlayerMMR(player)
end

--- Called by SeasonManager at season end to soft-reset ranked data.
---@param player Player
function RankedManager.applySeasonReset(player: Player)
    local profile = getProfile(player)
    if not profile or not profile.RankedData then return end

    local rd = profile.RankedData
    local currentMMR = rd.MMR or RANKED_CFG.DEFAULT_MMR
    local blend = SEASONS_CFG.SEASON_RESET_BLEND

    -- Soft-reset: blend toward default
    local newMMR = math.floor(currentMMR * (1 - blend) + RANKED_CFG.DEFAULT_MMR * blend)
    rd.MMR = clampMMR(newMMR)

    -- Reset season-specific placement if configured
    if SEASONS_CFG.SEASON_PLACEMENTS then
        rd.PlacementComplete = false
        rd.PlacementMatchesPlayed = 0
        rd.PlacementWins = 0
        rd.PlacementLosses = 0
    end

    print(("[RankedManager] Season reset for %s | Old MMR: %d → New MMR: %d"):format(
        player.Name, currentMMR, rd.MMR))
end

-- ─── Self Register ───────────────────────────────────────────────────────────
_G.RankedManager = RankedManager

print("[RankedManager] Online. MMR system, rank tiers, and placements ready.")
