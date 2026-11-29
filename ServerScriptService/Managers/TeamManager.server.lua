--[[
    TeamManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 5: Generic Team Architecture for Hand Cricket Arena.

    WHY THIS MODULE EXISTS:
      Provides a single team abstraction that works for TeamSize = 1 (1v1),
      TeamSize = 2 (2v2), and TeamSize = 3 (3v3). CricketGameplayService
      delegates all team-aware state queries here, keeping the gameplay
      engine mode-agnostic.

    TEAM RECORD STRUCTURE:
      TeamId        string    — unique identifier
      Players       Player[]  — ordered list (index 1 = captain/leader)
      TeamSize      number    — 1, 2, or 3
      Score         number    — total runs
      Wickets       number    — total wickets fallen
      BattingOrder  Player[]  — ordered batting queue
      BowlingOrder  Player[]  — ordered bowling rotation
      CurrentBatterIdx number — index into BattingOrder
      CurrentBowlerIdx number — index into BowlingOrder (cycles)
      Status        string    — Enums.TeamStatus
      PlayerStats   table     — { [userId]: { Runs, Balls, Wickets, BowlingBalls } }
      DismissedMap  table     — { [player]: true } if dismissed

    RESPONSIBILITIES:
      • createTeam(matchId, teamId, players, teamSize) — initialize team
      • getActiveBatter(matchId, teamId)               — current batting player
      • getActiveBowler(matchId, teamId)               — current bowling player
      • advanceBatter(matchId, teamId)                 — dismiss current, move to next
      • advanceBowler(matchId, teamId)                 — rotate bowler each over
      • recordBall(matchId, battingTeamId, bowlingTeamId, runs, isWicket)
      • recordPlayerContribution(matchId, player, runs, balls, wickets, bowlingBalls)
      • calculateMVP(matchId, winningTeamId)           — server-side MVP computation
      • getTeamScore(matchId, teamId)                  — returns score table
      • getTeamState(matchId, teamId)                  — full team snapshot
      • cleanupMatch(matchId)                          — remove all team records

    Location in Studio: ServerScriptService > Managers > TeamManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))

local MVP_WEIGHTS = GameConfig.MVP_WEIGHTS

-- ─── Internal State ───────────────────────────────────────────────────────────
-- _matchTeams[matchId] = { [teamId] = TeamRecord }
local _matchTeams: { [string]: { [string]: table } } = {}

-- ─── Private Helpers ──────────────────────────────────────────────────────────

local function generateTeamId(prefix: string): string
    return prefix .. "_" .. tostring(os.clock()):gsub("%.", "")
end

local function getTeamRecord(matchId: string, teamId: string): table?
    local mt = _matchTeams[matchId]
    if not mt then return nil end
    return mt[teamId]
end

-- ─── Public API ───────────────────────────────────────────────────────────────
local TeamManager = {}

--- Create a team for a match. Call this before match gameplay begins.
--- Initializes batting order, bowling rotation, and per-player stat tracking.
---@param matchId string
---@param teamId string   — e.g. "TeamA", "TeamB"
---@param players table   — ordered list of Player instances
---@param teamSize number — 1, 2, or 3
---@return table teamRecord
function TeamManager.createTeam(matchId: string, teamId: string, players: table, teamSize: number): table
    if not _matchTeams[matchId] then
        _matchTeams[matchId] = {}
    end

    -- Build batting order (same as player order by default)
    local battingOrder = {}
    for _, p in ipairs(players) do
        table.insert(battingOrder, p)
    end

    -- Build bowling order (same as player order, cycles)
    local bowlingOrder = {}
    for _, p in ipairs(players) do
        table.insert(bowlingOrder, p)
    end

    -- Initialize per-player stats
    local playerStats = {}
    for _, p in ipairs(players) do
        playerStats[p.UserId] = {
            Player       = p,
            Runs         = 0,
            Balls        = 0,    -- balls faced as batter
            Wickets      = 0,    -- wickets taken as bowler
            BowlingBalls = 0,    -- balls bowled
            NotOut       = true,
        }
    end

    local teamRecord = {
        TeamId           = teamId,
        MatchId          = matchId,
        Players          = players,
        Captain          = players[1],
        TeamSize         = teamSize,
        Score            = 0,
        Wickets          = 0,
        BattingOrder     = battingOrder,
        BowlingOrder     = bowlingOrder,
        CurrentBatterIdx = 1,
        CurrentBowlerIdx = 1,
        Status           = Enums.TeamStatus.Forming,
        PlayerStats      = playerStats,
        DismissedMap     = {},
        OversCompleted   = 0,
        BallsInCurrentOver = 0,
    }

    _matchTeams[matchId][teamId] = teamRecord

    print(("[TeamManager] Created team '%s' for match '%s' | Players: %d | Size: %d"):format(
        teamId, matchId, #players, teamSize))

    return teamRecord
end

--- Get the currently active batter for a team.
--- Returns nil if all batters are dismissed.
---@param matchId string
---@param teamId string
---@return Player?
function TeamManager.getActiveBatter(matchId: string, teamId: string): Player?
    local team = getTeamRecord(matchId, teamId)
    if not team then return nil end

    local idx = team.CurrentBatterIdx
    local order = team.BattingOrder
    if idx > #order then return nil end

    local batter = order[idx]
    -- Verify player is still connected
    if batter and batter.Parent then
        return batter
    end
    return nil
end

--- Get the currently active bowler for a team.
---@param matchId string
---@param teamId string
---@return Player?
function TeamManager.getActiveBowler(matchId: string, teamId: string): Player?
    local team = getTeamRecord(matchId, teamId)
    if not team then return nil end

    local idx = team.CurrentBowlerIdx
    local order = team.BowlingOrder
    if #order == 0 then return nil end

    -- Cycle index within bounds
    local bowlerIdx = ((idx - 1) % #order) + 1
    local bowler = order[bowlerIdx]

    if bowler and bowler.Parent then
        return bowler
    end
    -- Fallback: try first available bowler
    for _, p in ipairs(order) do
        if p and p.Parent then return p end
    end
    return nil
end

--- Dismiss the current batter and advance to next.
--- Returns the next batter, or nil if innings is over (all dismissed).
---@param matchId string
---@param teamId string
---@return Player? nextBatter, boolean allOut
function TeamManager.advanceBatter(matchId: string, teamId: string): (Player?, boolean)
    local team = getTeamRecord(matchId, teamId)
    if not team then return nil, true end

    local currentBatter = team.BattingOrder[team.CurrentBatterIdx]
    if currentBatter then
        team.DismissedMap[currentBatter] = true
        team.Wickets = team.Wickets + 1
        if team.PlayerStats[currentBatter.UserId] then
            team.PlayerStats[currentBatter.UserId].NotOut = false
        end
    end

    team.CurrentBatterIdx = team.CurrentBatterIdx + 1

    if team.CurrentBatterIdx > #team.BattingOrder then
        print(("[TeamManager] All batters dismissed for team '%s' in match '%s'"):format(teamId, matchId))
        return nil, true
    end

    local nextBatter = team.BattingOrder[team.CurrentBatterIdx]
    print(("[TeamManager] Batter advanced: team '%s' → %s"):format(teamId, nextBatter and nextBatter.Name or "None"))
    return nextBatter, false
end

--- Advance bowling rotation to next bowler (called each over).
---@param matchId string
---@param teamId string
---@return Player? newBowler
function TeamManager.advanceBowler(matchId: string, teamId: string): Player?
    local team = getTeamRecord(matchId, teamId)
    if not team then return nil end

    team.CurrentBowlerIdx = team.CurrentBowlerIdx + 1
    local bowler = TeamManager.getActiveBowler(matchId, teamId)
    print(("[TeamManager] Bowler advanced: team '%s' → %s"):format(teamId, bowler and bowler.Name or "None"))
    return bowler
end

--- Record a ball's outcome for both teams.
--- Call ONCE per ball: updates score, wickets, player stats.
---@param matchId string
---@param battingTeamId string
---@param bowlingTeamId string
---@param runs number        — runs scored this ball (0 if wicket)
---@param isWicket boolean   — whether the batter was dismissed
function TeamManager.recordBall(
    matchId: string,
    battingTeamId: string,
    bowlingTeamId: string,
    runs: number,
    isWicket: boolean
)
    local batTeam = getTeamRecord(matchId, battingTeamId)
    local bowlTeam = getTeamRecord(matchId, bowlingTeamId)
    if not batTeam or not bowlTeam then return end

    -- Update team score
    batTeam.Score = batTeam.Score + runs

    -- Update batter stats
    local activeBatter = TeamManager.getActiveBatter(matchId, battingTeamId)
    if activeBatter then
        local bStats = batTeam.PlayerStats[activeBatter.UserId]
        if bStats then
            bStats.Runs  = bStats.Runs + runs
            bStats.Balls = bStats.Balls + 1
        end
    end

    -- Update bowler stats
    local activeBowler = TeamManager.getActiveBowler(matchId, bowlingTeamId)
    if activeBowler then
        local bowlStats = bowlTeam.PlayerStats[activeBowler.UserId]
        if bowlStats then
            bowlStats.BowlingBalls = bowlStats.BowlingBalls + 1
            if isWicket then
                bowlStats.Wickets = bowlStats.Wickets + 1
            end
        end
    end

    -- Track balls in over
    batTeam.BallsInCurrentOver = (batTeam.BallsInCurrentOver or 0) + 1
    if batTeam.BallsInCurrentOver >= GameConfig.CRICKET.BALLS_PER_OVER then
        batTeam.OversCompleted = (batTeam.OversCompleted or 0) + 1
        batTeam.BallsInCurrentOver = 0
    end
end

--- Get current score/wickets snapshot for a team.
---@param matchId string
---@param teamId string
---@return table { Score, Wickets, OversCompleted, BallsInOver, CurrentBatterName, CurrentBowlerName }
function TeamManager.getTeamScore(matchId: string, teamId: string): table
    local team = getTeamRecord(matchId, teamId)
    if not team then
        return { Score = 0, Wickets = 0, OversCompleted = 0, BallsInOver = 0 }
    end

    local batter = TeamManager.getActiveBatter(matchId, teamId)
    local result = {
        Score              = team.Score,
        Wickets            = team.Wickets,
        OversCompleted     = team.OversCompleted or 0,
        BallsInOver        = team.BallsInCurrentOver or 0,
        CurrentBatterName  = batter and batter.DisplayName or "---",
        TeamSize           = team.TeamSize,
    }
    return result
end

--- Get complete team state snapshot (used for match state sync).
---@param matchId string
---@param teamId string
---@return table?
function TeamManager.getTeamState(matchId: string, teamId: string): table?
    local team = getTeamRecord(matchId, teamId)
    if not team then return nil end

    -- Build player stats list (safe for RemoteEvent serialization)
    local playerStatsList = {}
    for userId, stats in pairs(team.PlayerStats) do
        local p = stats.Player
        table.insert(playerStatsList, {
            UserId       = userId,
            DisplayName  = p and p.DisplayName or "Player",
            Runs         = stats.Runs,
            Balls        = stats.Balls,
            Wickets      = stats.Wickets,
            BowlingBalls = stats.BowlingBalls,
            NotOut       = stats.NotOut,
        })
    end

    local activeBatter = TeamManager.getActiveBatter(matchId, teamId)
    local activeBowler = TeamManager.getActiveBowler(matchId, teamId)

    return {
        TeamId             = team.TeamId,
        Score              = team.Score,
        Wickets            = team.Wickets,
        OversCompleted     = team.OversCompleted or 0,
        BallsInOver        = team.BallsInCurrentOver or 0,
        TeamSize           = team.TeamSize,
        Status             = team.Status,
        PlayerStats        = playerStatsList,
        ActiveBatterName   = activeBatter and activeBatter.DisplayName or "---",
        ActiveBatterUserId = activeBatter and activeBatter.UserId or 0,
        ActiveBowlerName   = activeBowler and activeBowler.DisplayName or "---",
        ActiveBowlerUserId = activeBowler and activeBowler.UserId or 0,
        CaptainName        = team.Captain and team.Captain.DisplayName or "---",
    }
end

--- Server-side MVP calculation for a completed match.
--- Uses configurable weights from GameConfig.MVP_WEIGHTS.
---@param matchId string
---@param winningTeamId string
---@return Player? mvpPlayer, table mvpStats
function TeamManager.calculateMVP(matchId: string, winningTeamId: string): (Player?, table)
    local mt = _matchTeams[matchId]
    if not mt then return nil, {} end

    local bestScore = -1
    local mvpPlayer = nil
    local mvpStats  = {}

    for teamId, team in pairs(mt) do
        local isWinningTeam = (teamId == winningTeamId)
        for _, stats in pairs(team.PlayerStats) do
            local p = stats.Player
            if not p or not p.Parent then continue end

            local score = 0
            score += stats.Runs * MVP_WEIGHTS.RunsScored
            score += stats.Wickets * MVP_WEIGHTS.WicketsTaken
            if isWinningTeam then
                score += MVP_WEIGHTS.WinBonus
            end

            if score > bestScore then
                bestScore = score
                mvpPlayer = p
                mvpStats = {
                    Runs         = stats.Runs,
                    Balls        = stats.Balls,
                    Wickets      = stats.Wickets,
                    BowlingBalls = stats.BowlingBalls,
                    MVPScore     = score,
                    TeamId       = teamId,
                    IsWinningTeam = isWinningTeam,
                }
            end
        end
    end

    if mvpPlayer then
        print(("[TeamManager] MVP for match '%s': %s (Score: %.1f)"):format(
            matchId, mvpPlayer.Name, bestScore))
    end

    return mvpPlayer, mvpStats
end

--- Get per-player contribution data for all teams in a match (for results screen).
---@param matchId string
---@return table { [teamId]: teamData }
function TeamManager.getMatchContributions(matchId: string): table
    local mt = _matchTeams[matchId]
    if not mt then return {} end

    local result = {}
    for teamId, team in pairs(mt) do
        local playerList = {}
        for _, stats in pairs(team.PlayerStats) do
            local p = stats.Player
            table.insert(playerList, {
                UserId      = p and p.UserId or 0,
                DisplayName = p and p.DisplayName or "Player",
                Runs        = stats.Runs,
                Balls       = stats.Balls,
                Wickets     = stats.Wickets,
                BowlingBalls= stats.BowlingBalls,
                NotOut      = stats.NotOut,
            })
        end
        result[teamId] = {
            TeamId  = teamId,
            Score   = team.Score,
            Wickets = team.Wickets,
            Players = playerList,
        }
    end
    return result
end

--- Get all players in a match across both teams.
---@param matchId string
---@return table allPlayers
function TeamManager.getAllPlayers(matchId: string): table
    local mt = _matchTeams[matchId]
    if not mt then return {} end
    local all = {}
    for _, team in pairs(mt) do
        for _, p in ipairs(team.Players) do
            table.insert(all, p)
        end
    end
    return all
end

--- Get team ID for a given player in a match.
---@param matchId string
---@param player Player
---@return string? teamId
function TeamManager.getPlayerTeamId(matchId: string, player: Player): string?
    local mt = _matchTeams[matchId]
    if not mt then return nil end
    for teamId, team in pairs(mt) do
        for _, p in ipairs(team.Players) do
            if p == player then return teamId end
        end
    end
    return nil
end

--- Check if a team has all batters dismissed (innings over).
---@param matchId string
---@param teamId string
---@return boolean
function TeamManager.isInningsOver(matchId: string, teamId: string): boolean
    local team = getTeamRecord(matchId, teamId)
    if not team then return true end
    -- Innings over when current batter idx exceeds the batting order
    return team.CurrentBatterIdx > #team.BattingOrder
end

--- Set team status.
---@param matchId string
---@param teamId string
---@param status string  Enums.TeamStatus value
function TeamManager.setTeamStatus(matchId: string, teamId: string, status: string)
    local team = getTeamRecord(matchId, teamId)
    if team then
        team.Status = status
    end
end

--- Remove all team records for a completed/aborted match.
---@param matchId string
function TeamManager.cleanupMatch(matchId: string)
    if _matchTeams[matchId] then
        _matchTeams[matchId] = nil
        print(("[TeamManager] Cleaned up teams for match '%s'"):format(matchId))
    end
end

--- Handle a player disconnecting mid-match (mark them as retired/absent).
---@param matchId string
---@param player Player
function TeamManager.handlePlayerDisconnect(matchId: string, player: Player)
    local mt = _matchTeams[matchId]
    if not mt then return end
    for _, team in pairs(mt) do
        if team.PlayerStats[player.UserId] then
            team.PlayerStats[player.UserId].NotOut = false
            team.DismissedMap[player] = true
            print(("[TeamManager] %s disconnected from match %s — marked as dismissed"):format(
                player.Name, matchId))
        end
    end
end

-- ─── Self Register ───────────────────────────────────────────────────────────
_G.TeamManager = TeamManager

print("[TeamManager] Online. Generic team architecture ready (supports TeamSize 1/2/3).")
