--[[
    StatisticManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4 + Phase 5: Player gameplay statistics tracking & aggregation.

    RESPONSIBILITIES:
      • Records match outcomes, runs, wickets, and ball counts
      • Calculates derived metrics (WinRate, StrikeRate, Avg Runs)
      • Triggers Achievement & Mission progress evaluation
      • Auto-persists stats into ProfileManager

    Location in Studio: ServerScriptService > Managers > StatisticManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StatisticManager = {}

function StatisticManager.recordMatchStats(
    player: Player,
    isWinner: boolean,
    isDraw: boolean,
    runsScored: number,
    wicketsTaken: number,
    ballsPlayed: number,
    extraFlags: { [string]: any }?
)
    -- Phase 5: Practice matches MUST pass IsPractice=true to avoid competitive stat recording.
    if extraFlags and extraFlags.IsPractice == true then
        print(("[StatisticManager] Skipping competitive stats for %s (Practice match)"):format(player.Name))
        return
    end
    local pm = _G.ProfileManager
    if not pm then return end

    local profile = pm.getProfile(player)
    if not profile then return end

    -- Base match counters
    profile.TotalMatches     += 1
    profile.TotalRuns        += runsScored
    profile.TotalWickets     += wicketsTaken
    profile.TotalBallsPlayed += ballsPlayed

    if isDraw then
        profile.Draws += 1
        profile.CurrentWinStreak = 0
    elseif isWinner then
        profile.Wins += 1
        profile.CurrentWinStreak += 1
        if profile.CurrentWinStreak > profile.LongestWinStreak then
            profile.LongestWinStreak = profile.CurrentWinStreak
        end
    else
        profile.Losses += 1
        profile.CurrentWinStreak = 0
    end

    -- Calculate WinRate
    if profile.TotalMatches > 0 then
        profile.WinRate = math.floor((profile.Wins / profile.TotalMatches) * 100)
    end

    -- Highest match score
    if runsScored > profile.HighestScore then
        profile.HighestScore = runsScored
    end

    -- Special match moments
    if extraFlags then
        if extraFlags.IsChase and runsScored > profile.HighestChase then
            profile.HighestChase = runsScored
        end
        if extraFlags.IsDefense and runsScored > profile.BestDefense then
            profile.BestDefense = runsScored
        end
    end

    print(("[StatisticManager] Updated stats for %s | Matches: %d | Wins: %d | Runs: %d | Wickets: %d"):format(
        player.Name, profile.TotalMatches, profile.Wins, profile.TotalRuns, profile.TotalWickets))

    -- Trigger Achievement evaluations
    local am = _G.AchievementManager
    if am then
        am.evaluateProgress(player, "first_match", profile.TotalMatches)
        am.evaluateProgress(player, "first_win", profile.Wins)
        am.evaluateProgress(player, "runs_100", profile.TotalRuns)
        am.evaluateProgress(player, "runs_500", profile.TotalRuns)
        am.evaluateProgress(player, "runs_1000", profile.TotalRuns)
        am.evaluateProgress(player, "matches_50", profile.TotalMatches)
        am.evaluateProgress(player, "matches_100", profile.TotalMatches)
        am.evaluateProgress(player, "win_streak_10", profile.LongestWinStreak)
        am.evaluateProgress(player, "highest_score", profile.HighestScore)

        if extraFlags and extraFlags.PerfectChase then
            am.evaluateProgress(player, "perfect_chase", 1)
        end
        if extraFlags and extraFlags.ClutchVictory then
            am.evaluateProgress(player, "clutch_victory", 1)
        end
    end

    -- Trigger Mission metric updates
    local mm = _G.MissionManager
    if mm then
        mm.updateMetric(player, "MatchesPlayed", 1)
        mm.updateMetric(player, "RunsScored", runsScored)
        mm.updateMetric(player, "WicketsTaken", wicketsTaken)
        if isWinner then
            mm.updateMetric(player, "MatchesWon", 1)
        end
        -- Phase 5: queue-type-specific metrics
        if extraFlags and extraFlags.QueueType then
            if extraFlags.QueueType == "Ranked" then
                mm.updateMetric(player, "RankedPlayed", 1)
            elseif extraFlags.QueueType == "Team2v2" or extraFlags.QueueType == "Team3v3" then
                mm.updateMetric(player, "TeamPlayed", 1)
            end
        end
    end

    pm.pushProfileToClient(player)
end

--- Record ranked-specific stats after a Ranked 1v1 match.
--- Called by RankedManager after MMR processing.
---@param player Player
---@param isWinner boolean
---@param mmrBefore number
---@param mmrAfter number
---@param rankBefore string
---@param rankAfter string
function StatisticManager.recordRankedStats(
    player: Player,
    isWinner: boolean,
    mmrBefore: number,
    mmrAfter: number,
    rankBefore: string,
    rankAfter: string
)
    local pm = _G.ProfileManager
    if not pm then return end
    local profile = pm.getProfile(player)
    if not profile or not profile.RankedData then return end

    local rd = profile.RankedData
    if isWinner then
        rd.RankedWins = (rd.RankedWins or 0) + 1
        rd.CurrentWinStreak = (rd.CurrentWinStreak or 0) + 1
        if rd.CurrentWinStreak > (rd.LongestRankedWinStreak or 0) then
            rd.LongestRankedWinStreak = rd.CurrentWinStreak
        end
    else
        rd.RankedLosses = (rd.RankedLosses or 0) + 1
        rd.CurrentWinStreak = 0
    end

    -- Achievement checks for ranked
    local am = _G.AchievementManager
    if am then
        am.evaluateProgress(player, "first_ranked_win", rd.RankedWins)
        if rankAfter == "Gold" or rankAfter == "Diamond" or rankAfter == "Master" or rankAfter == "Champion" then
            if rankAfter == "Gold"    then am.evaluateProgress(player, "reach_gold",    1) end
            if rankAfter == "Diamond" then am.evaluateProgress(player, "reach_diamond", 1) end
        end
        am.evaluateProgress(player, "win_streak_10", rd.CurrentWinStreak)
    end

    pm.pushProfileToClient(player)
end

--- Record team-mode specific stats (2v2 / 3v3).
---@param player Player
---@param isWinner boolean
---@param queueType string  "Team2v2" or "Team3v3"
---@param isMVP boolean?
function StatisticManager.recordTeamStats(
    player: Player,
    isWinner: boolean,
    queueType: string,
    isMVP: boolean?
)
    local pm = _G.ProfileManager
    if not pm then return end
    local profile = pm.getProfile(player)
    if not profile or not profile.TeamStats then return end

    local ts = profile.TeamStats
    if queueType == "Team2v2" then
        if isWinner then ts.Team2v2Wins  = (ts.Team2v2Wins  or 0) + 1
        else              ts.Team2v2Losses= (ts.Team2v2Losses or 0) + 1 end
    elseif queueType == "Team3v3" then
        if isWinner then ts.Team3v3Wins  = (ts.Team3v3Wins  or 0) + 1
        else              ts.Team3v3Losses= (ts.Team3v3Losses or 0) + 1 end
    end

    if isMVP then
        ts.TeamMVPCount = (ts.TeamMVPCount or 0) + 1
    end

    local am = _G.AchievementManager
    if am then
        local totalTeamWins = (ts.Team2v2Wins or 0) + (ts.Team3v3Wins or 0)
        am.evaluateProgress(player, "team_win_10", totalTeamWins)
        if isMVP then
            am.evaluateProgress(player, "team_mvp", 1)
        end
    end

    pm.pushProfileToClient(player)
end

-- Self-register into _G
_G["StatisticManager"] = StatisticManager

print("[StatisticManager] Initialized.")
return StatisticManager
