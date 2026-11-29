--[[
    MatchManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 3 + Phase 5: In-Match Server Orchestrator for Hand Cricket Arena.

    WHY THIS MODULE EXISTS:
      Manages player arrival, ready state confirmation, match initialization,
      player disconnect handling during active matches, match cleanup, results screen
      dispatch, and Play Again rematch re-queuing.

    WHERE PHASE 3 GAMEPLAY PLUGS IN:
      When both players are marked Ready in MatchManager, `initializeMatch()` is called.
      Phase 3 ball-by-ball hand cricket mechanics plug directly into `initializeMatch()`.

    HOW IT CONNECTS:
      TeleportManager ──(launches match)──> MatchManager (this file)
                                               ├─ uses PlayerStateManager
                                               ├─ updates LiveMatchFeedManager
                                               └─ handles PlayAgainRequest RemoteEvent

    Location in Studio: ServerScriptService > Managers > MatchManager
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
local Remotes         = ReplicatedStorage:WaitForChild("Remotes", 20)
local Events          = Remotes:WaitForChild("Events", 10)
local matchEndRE      = Events:WaitForChild(Enums.RemoteEvent.MatchEnd, 10) :: RemoteEvent
local playAgainRE     = Events:WaitForChild(Enums.RemoteEvent.PlayAgainRequest, 10) :: RemoteEvent
local notifyRE        = Events:WaitForChild(Enums.RemoteEvent.NotificationPush, 10) :: RemoteEvent

-- Helper managers
local function getPSM()
    return _G.PlayerStateManager
end

local function getFeedManager()
    return _G.LiveMatchFeedManager
end

local function getQM()
    return _G.QueueManager
end

local function getTeleportManager()
    return _G.TeleportManager
end

-- Active matches storage:
-- _activeMatches[matchId] = {
--   MatchId, Players (all), TeamA, TeamB, MatchMode, QueueType,
--   Ready, PlayAgain, StartTime, IsTeamMatch
-- }
local _activeMatches: { [string]: table } = {}

-- ─── Public API ───────────────────────────────────────────────────────────────
local MatchManager = {}

--- Called when a match is launched (simulated in Studio or on reserved server).
--- Phase 5: Extended to support team matches.
---
--- For RANKED_1V1: players = {p1, p2}, teamSplit = nil
--- For TEAM_2V2 : players = {p1,p2,p3,p4}, teamSplit = {TeamA={p1,p2}, TeamB={p3,p4}}
--- For TEAM_3V3 : players = {p1..p6}, teamSplit = {TeamA={p1,p2,p3}, TeamB={p4,p5,p6}}
---@param matchId string
---@param matchMode string  Enums.MatchMode value
---@param players table     flat ordered list of all Player instances
---@param teamSplit table?  { TeamA = Player[], TeamB = Player[] } or nil for 1v1
function MatchManager.startSimulatedMatch(matchId: string, matchMode: string, players: any, teamSplit: table?)
    local psm = getPSM()

    -- Normalize players input to table of Player instances
    local playerList = {}
    if typeof(players) == "Instance" and players:IsA("Player") then
        table.insert(playerList, players)
        if typeof(teamSplit) == "Instance" and teamSplit:IsA("Player") then
            table.insert(playerList, teamSplit)
            teamSplit = nil
        end
    elseif typeof(players) == "table" then
        playerList = players
    end

    local isTeamMatch = (matchMode == Enums.MatchMode.TEAM_2V2 or matchMode == Enums.MatchMode.TEAM_3V3)
    local teamSize = (matchMode == Enums.MatchMode.TEAM_3V3) and 3 or (matchMode == Enums.MatchMode.TEAM_2V2 and 2 or 1)

    -- Map queueType from matchMode
    local queueType = Enums.QueueType.Ranked
    if matchMode == Enums.MatchMode.TEAM_2V2 then queueType = Enums.QueueType.Team2v2
    elseif matchMode == Enums.MatchMode.TEAM_3V3 then queueType = Enums.QueueType.Team3v3 end

    -- Set all players to InMatch state
    for _, p in ipairs(playerList) do
        if p and p.Parent and psm then
            psm.setState(p, Enums.PlayerState.InMatch)
        end
    end

    -- For team matches, create TeamManager teams
    local teamAId = "TeamA"
    local teamBId = "TeamB"
    if isTeamMatch and teamSplit then
        local tm = _G.TeamManager
        if tm then
            tm.createTeam(matchId, teamAId, teamSplit.TeamA, teamSize)
            tm.createTeam(matchId, teamBId, teamSplit.TeamB, teamSize)
        end
    else
        -- 1v1: still create teams of size 1 for unified architecture
        local tm = _G.TeamManager
        if tm and #players >= 2 then
            tm.createTeam(matchId, teamAId, {players[1]}, 1)
            tm.createTeam(matchId, teamBId, {players[2]}, 1)
        end
    end

    -- Build player references
    local p1 = players[1]
    local p2 = (teamSplit and teamSplit.TeamB and teamSplit.TeamB[1]) or players[2]
    local teamA = teamSplit and teamSplit.TeamA or {p1}
    local teamB = teamSplit and teamSplit.TeamB or {p2}

    local matchRecord = {
        MatchId     = matchId,
        MatchMode   = matchMode,
        QueueType   = queueType,
        Players     = players,
        Player1     = p1,
        Player2     = p2,
        TeamA       = teamA,
        TeamB       = teamB,
        TeamAId     = teamAId,
        TeamBId     = teamBId,
        IsTeamMatch = isTeamMatch,
        TeamSize    = teamSize,
        Ready       = {},
        PlayAgain   = {},
        StartTime   = os.clock(),
    }
    for _, p in ipairs(players) do matchRecord.Ready[p] = true end

    _activeMatches[matchId] = matchRecord

    -- Initialize Stadium Feed
    local feed = getFeedManager()
    if feed then
        local p1Name = p1 and p1.DisplayName or "Team A"
        local p2Name = p2 and p2.DisplayName or "Team B"
        feed.updateFeed(matchId, {
            Player1Name = isTeamMatch and "Team A" or p1Name,
            Player2Name = isTeamMatch and "Team B" or p2Name,
            Score1      = 0,
            Score2      = 0,
            Overs       = "0.0 / 6.0",
            Status      = "In Progress",
            QueueType   = queueType,
        })
    end

    print(("[MatchManager] Match %s started | Mode: %s | Players: %d"):format(
        matchId, matchMode, #players))

    -- Hand off to CricketGameplayService
    MatchManager.initializeMatch(matchRecord)
end

--- Phase 3 gameplay initialization — delegates to CricketGameplayService.
--- CricketGameplayService must be loaded before MatchManager fires this
--- (guaranteed by Script load order in ServerScriptService).
---@param matchRecord table
function MatchManager.initializeMatch(matchRecord: table)
    print(("[MatchManager] Handing match %s off to CricketGameplayService."):format(matchRecord.MatchId))

    local cgs = _G.CricketGameplayService
    if cgs then
        task.spawn(function()
            cgs.startMatch(matchRecord)
        end)
    else
        warn("[MatchManager] CricketGameplayService not found in _G — ensure it is loaded before MatchManager.")
    end
end

--- End an active match, emit results to ALL players (supports 1v1 and team matches).
---@param matchId string
---@param winningTeamId string?   "TeamA", "TeamB", or nil for draw
---@param isDraw boolean?
function MatchManager.endMatch(matchId: string, winningTeamId: string?, isDraw: boolean?)
    local match = _activeMatches[matchId]
    if not match then return end

    local winnerTeam = match[winningTeamId] or {}  -- Players on winning team

    -- For 1v1 backward-compat: winningTeamId may be a Player table key "TeamA" or "TeamB"
    local function isWinner(p: Player): boolean
        if isDraw then return false end
        for _, wp in ipairs(winnerTeam) do
            if wp == p then return true end
        end
        return false
    end

    local winnerName = "Draw"
    if not isDraw and #winnerTeam > 0 then
        if match.IsTeamMatch then
            winnerName = (winningTeamId == match.TeamAId) and "Team A" or "Team B"
        else
            winnerName = winnerTeam[1] and winnerTeam[1].DisplayName or "Winner"
        end
    end

    -- Fire MatchEnd to all players in match
    for _, p in ipairs(match.Players or {match.Player1, match.Player2}) do
        if p and p.Parent then
            matchEndRE:FireClient(p, {
                MatchId     = matchId,
                IsWinner    = isWinner(p),
                IsDraw      = (isDraw == true),
                WinnerName  = winnerName,
                IsTeamMatch = match.IsTeamMatch or false,
                WinningTeam = winningTeamId or "",
            })
        end
    end

    local feed = getFeedManager()
    if feed then
        feed.updateFeed(matchId, {
            Status = isDraw and "Match Drawn" or (winnerName .. " Won!"),
        })
    end

    print(("[MatchManager] Match %s ended. Winner: %s"):format(
        matchId, winnerName))
end

--- Handle player disconnect during match (extended for team mode).
---@param player Player
function MatchManager.handleDisconnect(player: Player)
    for matchId, match in pairs(_activeMatches) do
        local isInMatch = false
        for _, p in ipairs(match.Players or {match.Player1, match.Player2}) do
            if p == player then isInMatch = true break end
        end
        if not isInMatch then continue end

        print(("[MatchManager] Player %s disconnected from match %s"):format(player.Name, matchId))

        -- Notify TeamManager of disconnect
        local teamMgr = _G.TeamManager
        if teamMgr then
            teamMgr.handlePlayerDisconnect(matchId, player)
        end

        local cgs = _G.CricketGameplayService
        local cgsGame = cgs and cgs.getGameState(matchId)
        if not cgsGame or cgsGame.Phase == Enums.MatchPhase.Finished then
            -- Determine forfeited team
            local playerTeamId = nil
            if match.TeamA then
                for _, p in ipairs(match.TeamA) do
                    if p == player then playerTeamId = match.TeamAId break end
                end
            end
            if not playerTeamId and match.TeamB then
                for _, p in ipairs(match.TeamB) do
                    if p == player then playerTeamId = match.TeamBId break end
                end
            end

            local winningTeamId = nil
            if playerTeamId == match.TeamAId then
                winningTeamId = match.TeamBId
            elseif playerTeamId == match.TeamBId then
                winningTeamId = match.TeamAId
            end

            MatchManager.endMatch(matchId, winningTeamId, false)
            _activeMatches[matchId] = nil

            -- Reset remaining players
            local psm = getPSM()
            for _, p in ipairs(match.Players or {match.Player1, match.Player2}) do
                if p ~= player and p and p.Parent then
                    if psm then psm.resetToIdle(p) end
                end
            end
        end
        break
    end
end

-- ─── Play Again / Rematch Remote Event Handling ────────────────────────────────

playAgainRE.OnServerEvent:Connect(function(player: Player, payload: any)
    if typeof(payload) ~= "table" then return end
    local matchId = payload.MatchId
    local wantsPlayAgain = payload.PlayAgain == true

    local match = _activeMatches[matchId]
    local tm = getTeleportManager()
    local qm = getQM()
    local psm = getPSM()

    if not wantsPlayAgain then
        -- Return player to Lobby: reset state and clean up match record
        if tm then tm.returnToLobby(player) end
        -- Remove match record if this player chooses to leave
        if match then
            _activeMatches[matchId] = nil
        end
        notifyRE:FireClient(player, {
            Title = "Returned to Lobby",
            Body  = "Welcome back to the Arena!",
            Icon  = "🏏",
        })
        return
    end

    if match then
        local otherPlayer = (match.Player1 == player) and match.Player2 or match.Player1
        -- If opponent has already left the server or is invalid, directly re-queue this player
        if not otherPlayer or typeof(otherPlayer) ~= "Instance" or not otherPlayer:IsA("Player") or not otherPlayer.Parent then
            print(("[MatchManager] Opponent absent for Play Again (%s). Re-queuing %s directly."):format(matchId, player.Name))
            local qt = match.QueueType
            _activeMatches[matchId] = nil

            if psm and player.Parent then psm.resetToIdle(player) end
            if qm and player.Parent then qm.joinQueue(player, qt, true) end
            notifyRE:FireClient(player, {
                Title = "Re-queuing",
                Body  = "Opponent left the match. Finding a new opponent...",
                Icon  = "🔄",
                Color = Color3.fromRGB(52, 200, 90),
            })
            return
        end

        match.PlayAgain[player] = true
        notifyRE:FireClient(player, {
            Title = "Play Again Requested",
            Body  = "Waiting for opponent...",
            Icon  = "🔄",
        })

        -- Check if BOTH players requested Play Again
        if match.PlayAgain[match.Player1] and match.PlayAgain[match.Player2] then
            print(("[MatchManager] Both players chose Play Again for match %s. Re-queuing..."):format(matchId))
            local p1, p2, qt = match.Player1, match.Player2, match.QueueType
            _activeMatches[matchId] = nil

            -- Reset states from InMatch → Idle before joinQueue sets them to InQueue
            if psm then
                if p1 and p1.Parent then psm.resetToIdle(p1) end
                if p2 and p2.Parent then psm.resetToIdle(p2) end
            end

            if qm then
                if p1 and p1.Parent then qm.joinQueue(p1, qt, true) end
                if p2 and p2.Parent then qm.joinQueue(p2, qt, true) end
            end
        end
    end
end)

Players.PlayerRemoving:Connect(function(player: Player)
    MatchManager.handleDisconnect(player)
end)

-- ─── Self Register ───────────────────────────────────────────────────────────
_G.MatchManager = MatchManager

print("[MatchManager] Online. In-Match orchestrator ready (Phase 3 Gameplay plugin point active).")
