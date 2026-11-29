--[[
    MatchmakingService.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 5: Matchmaking Orchestrator for Hand Cricket Arena.

    Phase 5 Changes:
      • processCasualQueue() REMOVED completely.
      • processRankedQueue() extended with MMR-based tolerance + expansion.
      • processTeam2v2Queue() ADDED — assembles 4 players (parties stay together).
      • processTeam3v3Queue() ADDED — assembles 6 players (parties stay together).
      • Team matches bypass Accept/Decline → go directly to TeamReady phase.
      • broadcastQueueStatuses() updated for new queue types.

    HOW IT CONNECTS:
      QueueManager (state storage)
          ↓  polled every POLL_INTERVAL seconds
      MatchmakingService  (this file)
          ↓  createRanked1v1Match() → MatchManager.startSimulatedMatch()
          ↓  createTeamMatch()      → MatchManager.startSimulatedMatch()
          ↓  sends MatchFound (1v1) or TeamMatchFound (team) to clients

    SERVER AUTHORITY:
      • All pairing done server-side
      • Clients cannot manipulate queue positions or match pairing
      • MMR validation is server-side

    Location in Studio: ServerScriptService > Services > MatchmakingService
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local HttpService        = game:GetService("HttpService")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig  = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

-- ─── Remotes ──────────────────────────────────────────────────────────────────
local Remotes         = ReplicatedStorage:WaitForChild("Remotes", 20)
local Events          = Remotes:WaitForChild("Events", 10)
local matchFoundRE    = Events:WaitForChild((Enums.RemoteEvent and Enums.RemoteEvent.MatchFound) or "MatchFound",       10) :: RemoteEvent
local teamMatchFoundRE= Events:WaitForChild((Enums.RemoteEvent and Enums.RemoteEvent.TeamMatchFound) or "TeamMatchFound",   10) :: RemoteEvent
local matchDeclinedRE = Events:WaitForChild((Enums.RemoteEvent and Enums.RemoteEvent.MatchDeclined) or "MatchDeclined",    10) :: RemoteEvent
local statusRE        = Events:WaitForChild((Enums.RemoteEvent and Enums.RemoteEvent.QueueStatusUpdate) or "QueueStatusUpdate",10) :: RemoteEvent
local notifyRE        = Events:WaitForChild((Enums.RemoteEvent and Enums.RemoteEvent.NotificationPush) or "NotificationPush", 10) :: RemoteEvent
local matchResponseRE = Events:WaitForChild((Enums.RemoteEvent and Enums.RemoteEvent.MatchResponse) or "MatchResponse",    10) :: RemoteEvent

-- Helper getters
local function getQueueManager()    return _G.QueueManager    end
local function getMatchManager()    return _G.MatchManager     end
local function getPSM()             return _G.PlayerStateManager end
local function getPartyManager()    return _G.PartyManager    end
local function getTeleportManager() return _G.TeleportManager end

-- ─── Config ───────────────────────────────────────────────────────────────────
local MM_CFG = (GameConfig and GameConfig.MATCHMAKING) or {
    MATCH_ACCEPT_TIMEOUT      = 10,
    RANKED_MATCH_SIZE         = 2,
    TEAM_2V2_MATCH_SIZE       = 4,
    TEAM_3V3_MATCH_SIZE       = 6,
    POLL_INTERVAL             = 3,
    QUEUE_SPAM_COOLDOWN       = 4,
    MAX_WAIT_DISPLAY          = 299,
    STATUS_BROADCAST_INTERVAL = 5,
    TEAM_READY_TIMEOUT        = 30,
}
local RANKED_CFG = (GameConfig and GameConfig.RANKED) or {
    DEFAULT_MMR              = 1000,
    SEARCH_TOLERANCE_BASE    = 150,
    SEARCH_EXPANSION_PER_SEC = 10,
    MAX_SEARCH_EXPANSION     = 600,
    EXPANSION_START_DELAY    = 15,
}
local POLL_INTERVAL = MM_CFG.POLL_INTERVAL or 3

-- ─── Pending 1v1 Match Records ────────────────────────────────────────────────
-- For Ranked 1v1 only — team matches do not require Accept/Decline.
-- _pendingMatches[matchId] = { p1, p2, queueType, created, responses: {} }
local _pendingMatches: { [string]: table } = {}

-- ─── Helpers ──────────────────────────────────────────────────────────────────

local function generateMatchId(): string
    return HttpService:GenerateGUID(false):sub(1, 16)
end

local function safePlayer(p: Player?): boolean
    return p ~= nil and p.Parent ~= nil
end

--- Check if two players are within MMR tolerance (accounting for queue wait time expansion).
local function isMMRCompatible(entry1: table, entry2: table): boolean
    local now = os.clock()
    local wait1 = now - entry1.JoinTime
    local wait2 = now - entry2.JoinTime

    -- Expansion begins after EXPANSION_START_DELAY seconds
    local expansion1 = math.max(0, wait1 - RANKED_CFG.EXPANSION_START_DELAY)
        * RANKED_CFG.SEARCH_EXPANSION_PER_SEC
    local expansion2 = math.max(0, wait2 - RANKED_CFG.EXPANSION_START_DELAY)
        * RANKED_CFG.SEARCH_EXPANSION_PER_SEC

    -- Effective tolerance = base + expansion from either player's wait time
    local tolerance = RANKED_CFG.SEARCH_TOLERANCE_BASE
        + math.min(math.max(expansion1, expansion2), RANKED_CFG.MAX_SEARCH_EXPANSION)

    return math.abs(entry1.MMR - entry2.MMR) <= tolerance
end

--- Assemble a group of exactly `needed` players from a queue, respecting party membership.
--- Players in the same party are always placed together on the same team.
---@param queue table       — list of queue entries
---@param needed number     — total players needed
---@param teamSize number   — players per team
---@return table? group     — flat list of Player objects, or nil if not enough
---@return table? teamSplit — { teamA: Player[], teamB: Player[] } or nil
local function assembleTeamGroup(queue: table, needed: number, teamSize: number): (table?, table?)
    if #queue < needed then return nil, nil end

    -- Collect parties and solo players
    local parties: { [string]: table } = {}    -- partyId → entries
    local solos:   table               = {}    -- entries without a party

    for _, entry in ipairs(queue) do
        if entry.PartyId then
            if not parties[entry.PartyId] then
                parties[entry.PartyId] = {}
            end
            table.insert(parties[entry.PartyId], entry)
        else
            table.insert(solos, entry)
        end
    end

    -- Build slots for two teams
    local teamA: table = {}
    local teamB: table = {}

    local function addToTeam(team: table, entries: table): boolean
        if #team + #entries > teamSize then return false end
        for _, e in ipairs(entries) do
            table.insert(team, e)
        end
        return true
    end

    -- Fill team A first with parties, then solos; then team B
    for _, partyEntries in pairs(parties) do
        if #partyEntries <= teamSize then
            if #teamA < teamSize then
                if not addToTeam(teamA, partyEntries) then
                    if not addToTeam(teamB, partyEntries) then
                        break -- can't fit this party, skip for now
                    end
                end
            else
                addToTeam(teamB, partyEntries)
            end
        end
    end

    for _, solo in ipairs(solos) do
        if #teamA < teamSize then
            table.insert(teamA, solo)
        elseif #teamB < teamSize then
            table.insert(teamB, solo)
        else
            break
        end
    end

    if #teamA < teamSize or #teamB < teamSize then
        return nil, nil
    end

    -- Build flat player list
    local allEntries = {}
    for _, e in ipairs(teamA) do table.insert(allEntries, e) end
    for _, e in ipairs(teamB) do table.insert(allEntries, e) end

    local playersA = {}
    local playersB = {}
    for _, e in ipairs(teamA) do table.insert(playersA, e.Player) end
    for _, e in ipairs(teamB) do table.insert(playersB, e.Player) end

    local allPlayers = {}
    for _, p in ipairs(playersA) do table.insert(allPlayers, p) end
    for _, p in ipairs(playersB) do table.insert(allPlayers, p) end

    return allPlayers, { TeamA = playersA, TeamB = playersB, Entries = allEntries }
end

--- Remove assembled entries from a queue (by player reference).
local function removeFromQueue(queue: table, players: table)
    local removing = {}
    for _, p in ipairs(players) do removing[p] = true end
    for i = #queue, 1, -1 do
        if removing[queue[i].Player] then
            table.remove(queue, i)
        end
    end
end

-- ─── Ranked 1v1 Queue Processing ──────────────────────────────────────────────

local function processRankedQueue()
    local qm = getQueueManager()
    if not qm then return end

    local queue = qm.getQueue(Enums.QueueType.Ranked)
    if #queue == 0 then return end

    -- 1. If 2+ players in queue, match by MMR tolerance
    if #queue >= 2 then
        table.sort(queue, function(a, b) return a.MMR < b.MMR end)
        local matched = {}

        for i = 1, #queue do
            if matched[queue[i]] then continue end

            local e1 = queue[i]
            if not safePlayer(e1.Player) then
                qm.leaveQueue(e1.Player)
                continue
            end

            for j = i + 1, #queue do
                if matched[queue[j]] then continue end

                local e2 = queue[j]
                if not safePlayer(e2.Player) then
                    qm.leaveQueue(e2.Player)
                    continue
                end

                if isMMRCompatible(e1, e2) then
                    matched[e1] = true
                    matched[e2] = true

                    local matchId = generateMatchId()
                    local p1, p2 = e1.Player, e2.Player

                    -- Remove from queue
                    qm.leaveQueue(p1, Enums.QueueType.Ranked)
                    qm.leaveQueue(p2, Enums.QueueType.Ranked)

                    -- Set state to MatchFound for both
                    local psm = getPSM()
                    if psm then
                        psm.setState(p1, Enums.PlayerState.MatchFound)
                        psm.setState(p2, Enums.PlayerState.MatchFound)
                    end

                    -- Store pending record (waits for both to accept)
                    _pendingMatches[matchId] = {
                        MatchId   = matchId,
                        QueueType = Enums.QueueType.Ranked,
                        MatchMode = Enums.MatchMode.RANKED_1V1,
                        P1        = p1,
                        P2        = p2,
                        P1MMR     = e1.MMR,
                        P2MMR     = e2.MMR,
                        Created   = os.clock(),
                        Responses = {},
                        Timeout   = MM_CFG.MATCH_ACCEPT_TIMEOUT or 10,
                    }

                    -- Fire MatchFound to both clients
                    local payload1 = {
                        MatchId      = matchId,
                        QueueType    = Enums.QueueType.Ranked,
                        MatchMode    = Enums.MatchMode.RANKED_1V1,
                        OpponentName = p2.DisplayName,
                        OpponentId   = p2.UserId,
                        TimeLimit    = MM_CFG.MATCH_ACCEPT_TIMEOUT or 10,
                        YourMMR      = e1.MMR,
                        OpponentMMR  = e2.MMR,
                    }
                    local payload2 = {
                        MatchId      = matchId,
                        QueueType    = Enums.QueueType.Ranked,
                        MatchMode    = Enums.MatchMode.RANKED_1V1,
                        OpponentName = p1.DisplayName,
                        OpponentId   = p1.UserId,
                        TimeLimit    = MM_CFG.MATCH_ACCEPT_TIMEOUT or 10,
                        YourMMR      = e2.MMR,
                        OpponentMMR  = e1.MMR,
                    }

                    matchFoundRE:FireClient(p1, payload1)
                    matchFoundRE:FireClient(p2, payload2)
                    SignalBus:Fire(Enums.Signal.MatchFound, matchId, p1, p2, Enums.QueueType.Ranked)

                    print(("[MatchmakingService] RANKED match found: %s (MMR:%d) vs %s (MMR:%d) | ID: %s"):format(
                        p1.Name, e1.MMR, p2.Name, e2.MMR, matchId))

                    -- Start accept timeout
                    task.delay(MM_CFG.MATCH_ACCEPT_TIMEOUT or 10, function()
                        local pending = _pendingMatches[matchId]
                        if pending then
                            -- Auto-decline: one or both didn't respond
                            _pendingMatches[matchId] = nil
                            for _, pp in ipairs({p1, p2}) do
                                if safePlayer(pp) then
                                    if psm then psm.resetToIdle(pp) end
                                    matchDeclinedRE:FireClient(pp, { MatchId = matchId, Reason = "Timeout" })
                                end
                            end
                            print(("[MatchmakingService] Ranked match %s timed out (no response)"):format(matchId))
                        end
                    end)

                    return
                end
            end
        end
    end

    -- 2. Solo / Single-Player Fallback: If only 1 player is searching (or in Studio / waited >= 8s), pair with Ranked Bot
    local now = os.clock()
    for _, entry in ipairs(queue) do
        local p = entry.Player
        if safePlayer(p) then
            local waitTime = now - entry.JoinTime
            local isStudio = RunService:IsStudio()
            local totalPlayers = #Players:GetPlayers()
            if totalPlayers <= 1 or isStudio or waitTime >= 8 then
                qm.leaveQueue(p, Enums.QueueType.Ranked)
                local psm = getPSM()
                if psm then psm.setState(p, Enums.PlayerState.InMatch) end

                notifyRE:FireClient(p, {
                    Title = "Opponent Found",
                    Body  = "Challenger matched! Entering arena...",
                    Icon  = "🏆",
                    Color = Color3.fromRGB(245, 180, 20),
                })

                task.delay(1.0, function()
                    local cgs = _G.CricketGameplayService
                    if cgs and cgs.startSoloTest then
                        cgs.startSoloTest(p)
                    end
                end)
                break
            end
        end
    end
end

-- ─── 1v1 Accept / Decline Handling ────────────────────────────────────────────

matchResponseRE.OnServerEvent:Connect(function(player: Player, payload: table)
    if typeof(payload) ~= "table" then return end

    local matchId  = tostring(payload.MatchId or "")
    local accepted = payload.Accepted == true

    local pending = _pendingMatches[matchId]
    if not pending then return end

    -- Ensure this player is part of this match
    if pending.P1 ~= player and pending.P2 ~= player then return end

    pending.Responses[player] = accepted

    local psm = getPSM()

    if not accepted then
        -- One declined — abort for both
        _pendingMatches[matchId] = nil

        for _, pp in ipairs({pending.P1, pending.P2}) do
            if safePlayer(pp) then
                if psm then psm.resetToIdle(pp) end
                matchDeclinedRE:FireClient(pp, { MatchId = matchId, Reason = "Declined" })
                notifyRE:FireClient(pp, {
                    Title = "Match Declined",
                    Body  = "The match was declined. Back to lobby.",
                    Icon  = "❌",
                    Color = Color3.fromRGB(200, 60, 60),
                })
            end
        end
        SignalBus:Fire(Enums.Signal.MatchDeclined, matchId)
        print(("[MatchmakingService] Ranked match %s declined by %s"):format(matchId, player.Name))
        return
    end

    -- Mark as accepting
    if psm then psm.setState(player, Enums.PlayerState.AcceptingMatch) end

    -- Check if both have accepted
    local p1Accepted = pending.Responses[pending.P1] == true
    local p2Accepted = pending.Responses[pending.P2] == true

    if p1Accepted and p2Accepted then
        _pendingMatches[matchId] = nil
        SignalBus:Fire(Enums.Signal.MatchAccepted, matchId)

        -- Initiate teleport / start simulated match
        local tm = getTeleportManager()
        if tm then
            tm.initiateMatchTeleport(pending.P1, pending.P2, matchId, pending.QueueType)
        else
            local mm = getMatchManager()
            if mm then
                mm.startSimulatedMatch(matchId, pending.MatchMode, {pending.P1, pending.P2}, nil)
            end
        end

        print(("[MatchmakingService] Ranked match %s fully accepted → starting"):format(matchId))
    end
end)

-- ─── Team 2v2 Queue Processing ────────────────────────────────────────────────

local function processTeam2v2Queue()
    local qm = getQueueManager()
    if not qm then return end

    local queue = qm.getQueue(Enums.QueueType.Team2v2)
    if #queue < MM_CFG.TEAM_2V2_MATCH_SIZE then return end

    local allPlayers, split = assembleTeamGroup(queue, MM_CFG.TEAM_2V2_MATCH_SIZE, 2)
    if not allPlayers or not split then return end

    -- Validate all players still connected
    for _, p in ipairs(allPlayers) do
        if not safePlayer(p) then
            qm.leaveQueue(p, Enums.QueueType.Team2v2)
            return
        end
    end

    -- Remove all from queue
    for _, p in ipairs(allPlayers) do
        qm.leaveQueue(p, Enums.QueueType.Team2v2)
    end

    local matchId = generateMatchId()
    local psm = getPSM()

    -- Set states to TeamReady
    for _, p in ipairs(allPlayers) do
        if psm then psm.setState(p, Enums.PlayerState.TeamReady) end
    end

    -- Fire TeamMatchFound to all players
    local teamANames = {}
    local teamBNames = {}
    for _, p in ipairs(split.TeamA) do table.insert(teamANames, p.DisplayName) end
    for _, p in ipairs(split.TeamB) do table.insert(teamBNames, p.DisplayName) end

    local teamPayload = {
        MatchId   = matchId,
        QueueType = Enums.QueueType.Team2v2,
        MatchMode = Enums.MatchMode.TEAM_2V2,
        TeamA     = teamANames,
        TeamB     = teamBNames,
        Timeout   = MM_CFG.TEAM_READY_TIMEOUT or 30,
    }
    for _, p in ipairs(allPlayers) do
        local inTeamA = false
        for _, ta in ipairs(split.TeamA) do if ta == p then inTeamA = true break end end
        local personalPayload = {
            MatchId   = matchId,
            QueueType = Enums.QueueType.Team2v2,
            MatchMode = Enums.MatchMode.TEAM_2V2,
            TeamA     = teamANames,
            TeamB     = teamBNames,
            YourTeam  = inTeamA and "TeamA" or "TeamB",
            Timeout   = MM_CFG.TEAM_READY_TIMEOUT or 30,
        }
        teamMatchFoundRE:FireClient(p, personalPayload)
    end

    SignalBus:Fire(Enums.Signal.TeamMatchAssembled, matchId, split.TeamA, split.TeamB)

    print(("[MatchmakingService] TEAM 2v2 assembled | ID: %s | TeamA: [%s] TeamB: [%s]"):format(
        matchId, table.concat(teamANames, ", "), table.concat(teamBNames, ", ")))

    -- Start match after short ready window
    task.delay(5, function()
        local mm = getMatchManager()
        if mm then
            mm.startSimulatedMatch(matchId, Enums.MatchMode.TEAM_2V2, allPlayers, split)
        end
    end)
end

-- ─── Team 3v3 Queue Processing ────────────────────────────────────────────────

local function processTeam3v3Queue()
    local qm = getQueueManager()
    if not qm then return end

    local queue = qm.getQueue(Enums.QueueType.Team3v3)
    local reqSize = MM_CFG.TEAM_3V3_MATCH_SIZE or 6
    if #queue < reqSize then return end

    local allPlayers, split = assembleTeamGroup(queue, reqSize, 3)
    if not allPlayers or not split then return end

    for _, p in ipairs(allPlayers) do
        if not safePlayer(p) then
            qm.leaveQueue(p, Enums.QueueType.Team3v3)
            return
        end
    end

    for _, p in ipairs(allPlayers) do
        qm.leaveQueue(p, Enums.QueueType.Team3v3)
    end

    local matchId = generateMatchId()
    local psm = getPSM()

    for _, p in ipairs(allPlayers) do
        if psm then psm.setState(p, Enums.PlayerState.TeamReady) end
    end

    local teamANames = {}
    local teamBNames = {}
    for _, p in ipairs(split.TeamA) do table.insert(teamANames, p.DisplayName) end
    for _, p in ipairs(split.TeamB) do table.insert(teamBNames, p.DisplayName) end

    for _, p in ipairs(allPlayers) do
        local inTeamA = false
        for _, ta in ipairs(split.TeamA) do if ta == p then inTeamA = true break end end
        teamMatchFoundRE:FireClient(p, {
            MatchId   = matchId,
            QueueType = Enums.QueueType.Team3v3,
            MatchMode = Enums.MatchMode.TEAM_3V3,
            TeamA     = teamANames,
            TeamB     = teamBNames,
            YourTeam  = inTeamA and "TeamA" or "TeamB",
            Timeout   = MM_CFG.TEAM_READY_TIMEOUT or 30,
        })
    end

    SignalBus:Fire(Enums.Signal.TeamMatchAssembled, matchId, split.TeamA, split.TeamB)

    print(("[MatchmakingService] TEAM 3v3 assembled | ID: %s | TeamA: [%s] TeamB: [%s]"):format(
        matchId, table.concat(teamANames, ", "), table.concat(teamBNames, ", ")))

    task.delay(5, function()
        local mm = getMatchManager()
        if mm then
            mm.startSimulatedMatch(matchId, Enums.MatchMode.TEAM_3V3, allPlayers, split)
        end
    end)
end

-- ─── Queue Status Broadcast ───────────────────────────────────────────────────

local function broadcastQueueStatuses()
    local qm = getQueueManager()
    if not qm then return end

    for _, queueType in ipairs({Enums.QueueType.Ranked, Enums.QueueType.Team2v2, Enums.QueueType.Team3v3}) do
        local queue = qm.getQueue(queueType)
        for _, entry in ipairs(queue) do
            local p = entry.Player
            if not safePlayer(p) then continue end

            local modeSize = 2
            for _, mode in pairs(GameConfig.MATCH_MODES) do
                if mode.QueueType == queueType then modeSize = mode.TotalPlayers end
            end

            statusRE:FireClient(p, {
                Status        = "Searching",
                QueueType     = queueType,
                QueueSize     = #queue,
                TotalNeeded   = modeSize,
                EstimatedWait = qm.getEstimatedWait(p),
            })
        end
    end
end

-- ─── Main Poll Loop (throttled, not per-frame) ───────────────────────────────
local _accumulator = 0
local _broadcastAcc = 0
local BROADCAST_INTERVAL = GameConfig.MATCHMAKING.STATUS_BROADCAST_INTERVAL or 5

RunService.Heartbeat:Connect(function(dt: number)
    _accumulator += dt
    _broadcastAcc += dt

    if _accumulator >= POLL_INTERVAL then
        _accumulator = 0

        -- Process each queue in separate coroutines to prevent one blocking another
        task.spawn(processRankedQueue)
        task.spawn(processTeam2v2Queue)
        task.spawn(processTeam3v3Queue)
    end

    if _broadcastAcc >= BROADCAST_INTERVAL then
        _broadcastAcc = 0
        task.spawn(broadcastQueueStatuses)
    end
end)

print("[MatchmakingService] Online. Queues: Ranked 1v1 (MMR), Team 2v2, Team 3v3. (Casual: REMOVED)")
