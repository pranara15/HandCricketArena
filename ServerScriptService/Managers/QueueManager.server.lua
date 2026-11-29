--[[
    QueueManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Authoritative Queue Storage and Operations for Hand Cricket Arena.

    Phase 5 Changes:
      • Casual queue REMOVED (no longer a player-facing mode).
      • Team2v2 and Team3v3 queues ADDED.
      • Queue entries now carry PartyId and PartySize for team assembly.
      • isQueueTypeValid() updated to reject Casual.
      • joinQueue() validates party size against match mode rules.
      • Shared infrastructure (leaveQueue, getQueue, cleanup) unchanged.

    HOW IT CONNECTS:
      InteractionSystem / Remotes (JoinQueue, LeaveQueue)
          ↓  call joinQueue(), leaveQueue()
      QueueManager  (this file)
          ↓  uses PlayerStateManager to validate and set player state
          ↓  read by MatchmakingService to form matches

    Location in Studio: ServerScriptService > Managers > QueueManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage   = game:GetService("ReplicatedStorage")
local Players             = game:GetService("Players")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig  = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

-- ─── Remotes ──────────────────────────────────────────────────────────────────
local Remotes      = ReplicatedStorage:WaitForChild("Remotes", 20)
local Events       = Remotes:WaitForChild("Events", 10)
local joinRE       = Events:WaitForChild(Enums.RemoteEvent.JoinQueue, 10) :: RemoteEvent
local leaveRE      = Events:WaitForChild(Enums.RemoteEvent.LeaveQueue, 10) :: RemoteEvent
local statusRE     = Events:WaitForChild(Enums.RemoteEvent.QueueStatusUpdate, 10) :: RemoteEvent
local notifyRE     = Events:WaitForChild(Enums.RemoteEvent.NotificationPush, 10) :: RemoteEvent

-- Wait for PlayerStateManager
local function getPSM()
    return _G.PlayerStateManager
end

local function getPartyManager()
    return _G.PartyManager
end

local function getRankedManager()
    return _G.RankedManager
end

-- ─── Internal State ───────────────────────────────────────────────────────────
-- Phase 5: Casual removed. Ranked + Team2v2 + Team3v3.
-- Entry structure:
--   { Player, UserId, Username, QueueType, JoinTime, MMR, PartyId?, PartySize }
local _queues = {
    [(Enums.QueueType and Enums.QueueType.Ranked) or "Ranked"]         = {},
    [(Enums.QueueType and Enums.QueueType.Team2v2) or "Team2v2"]       = {},
    [(Enums.QueueType and Enums.QueueType.Team3v3) or "Team3v3"]       = {},
    [(Enums.QueueType and Enums.QueueType.Tournament) or "Tournament"] = {},  -- future stub, not player-facing
}

-- Cooldown tracking for anti-spam: _lastQueueAction[player] = os.clock()
local _lastQueueAction: { [Player]: number } = {}

-- ─── Helper Functions ─────────────────────────────────────────────────────────

local function isQueueTypeValid(queueType: string): boolean
    -- Phase 5: Casual is NOT valid for player-facing queuing
    return queueType == Enums.QueueType.Ranked
        or queueType == Enums.QueueType.Team2v2
        or queueType == Enums.QueueType.Team3v3
end

--- Get the match mode config entry for a given queue type
local function getMatchMode(queueType: string): table?
    for _, mode in pairs(GameConfig.MATCH_MODES) do
        if mode.QueueType == queueType then
            return mode
        end
    end
    return nil
end

--- Get display label for queue type
local function getQueueLabel(queueType: string): string
    if queueType == Enums.QueueType.Ranked then return "Ranked 1v1" end
    if queueType == Enums.QueueType.Team2v2 then return "Team 2v2" end
    if queueType == Enums.QueueType.Team3v3 then return "Team 3v3" end
    return queueType
end

-- ─── Public API ───────────────────────────────────────────────────────────────
local QueueManager = {}

--- Check if player is currently in any queue
---@param player Player
---@return string?  QueueType if in queue, else nil
function QueueManager.getPlayerQueue(player: Player): string?
    for queueType, queue in pairs(_queues) do
        for _, entry in ipairs(queue) do
            if entry.Player == player then
                return queueType
            end
        end
    end
    return nil
end

--- Get count of players in a queue
---@param queueType string
---@return number
function QueueManager.getQueueSize(queueType: string): number
    local queue = _queues[queueType]
    return queue and #queue or 0
end

--- Return copy of active entries in a queue
---@param queueType string
---@return table
function QueueManager.getQueue(queueType: string): table
    local queue = _queues[queueType]
    if not queue then return {} end
    local copy = {}
    for i, entry in ipairs(queue) do
        copy[i] = entry
    end
    return copy
end

--- Calculate player's position in queue (1-indexed)
---@param player Player
---@return number? position, string? queueType
function QueueManager.getPlayerPosition(player: Player): (number?, string?)
    for queueType, queue in pairs(_queues) do
        for i, entry in ipairs(queue) do
            if entry.Player == player then
                return i, queueType
            end
        end
    end
    return nil, nil
end

--- Calculate estimated wait time in seconds for a player
---@param player Player
---@return number estimatedWaitSeconds
function QueueManager.getEstimatedWait(player: Player): number
    local pos, queueType = QueueManager.getPlayerPosition(player)
    if not pos or not queueType then return 0 end

    local matchSize = 2
    local mode = getMatchMode(queueType)
    if mode then matchSize = mode.TotalPlayers end

    local matchesAhead = math.floor((pos - 1) / matchSize)
    return math.clamp(matchesAhead * 10 + 5, 5, GameConfig.MATCHMAKING.MAX_WAIT_DISPLAY)
end

--- Attempt to join a player into a specific queue.
--- Validates: queue type validity, party size rules, anti-spam cooldown, state.
---@param player Player
---@param queueType string
---@param bypassCooldown boolean?  Set true for server-initiated re-queues
---@param partyId string?          Party ID if queuing as part of a party
---@return boolean success, string? errorMessage
function QueueManager.joinQueue(
    player: Player,
    queueType: string,
    bypassCooldown: boolean?,
    partyId: string?
): (boolean, string?)
    -- 1. Anti-Exploit: Validate queue type (Casual is NOT valid)
    if typeof(queueType) ~= "string" or not isQueueTypeValid(queueType) then
        return false, "Invalid queue type requested"
    end

    -- 2. Anti-Exploit: Ranked 1v1 rejects party queuing
    local mode = getMatchMode(queueType)
    if mode and not mode.PartyAllowed and partyId then
        return false, "Parties are not allowed in Ranked 1v1"
    end

    -- 3. Party size validation
    if partyId then
        local pm = getPartyManager()
        if pm then
            local party = pm.getPartyRecord(partyId)
            if party then
                local partySize = #party.Members
                local maxSize = mode and mode.MaxPartySize or 1
                if partySize > maxSize then
                    return false, ("Party size %d exceeds maximum %d for %s"):format(
                        partySize, maxSize, getQueueLabel(queueType))
                end
            end
        end
    end

    -- 4. Anti-Spam: Rate limit requests (skip for server-initiated re-queues)
    local now = os.clock()
    if not bypassCooldown then
        local lastAction = _lastQueueAction[player] or 0
        if now - lastAction < GameConfig.MATCHMAKING.QUEUE_SPAM_COOLDOWN then
            return false, "Please wait before queuing again"
        end
    end
    _lastQueueAction[player] = now

    -- 5. Check existing state & duplicate queue entries
    local psm = getPSM()
    if psm then
        local currentState = psm.getState(player)
        if currentState == Enums.PlayerState.InQueue
            or currentState == Enums.PlayerState.MatchFound
            or currentState == Enums.PlayerState.AcceptingMatch
            or currentState == Enums.PlayerState.TeleportPending
            or currentState == Enums.PlayerState.TeamReady then
            return false, "Already in queue or match"
        end
    end

    local existingQueue = QueueManager.getPlayerQueue(player)
    if existingQueue then
        return false, "Already queued in " .. getQueueLabel(existingQueue)
    end

    -- 6. State transition validation
    if psm then
        local ok, err = psm.setState(player, Enums.PlayerState.InQueue)
        if not ok then
            return false, err or "State change rejected"
        end
    end

    -- 7. Fetch MMR for Ranked queue (placeholder for non-ranked)
    local mmr = 1000
    if queueType == Enums.QueueType.Ranked then
        local rm = getRankedManager()
        if rm then
            mmr = rm.getQueueMMR(player)
        end
    end

    -- 8. Determine party size
    local partySize = 1
    if partyId then
        local pm = getPartyManager()
        if pm then
            local party = pm.getPartyRecord(partyId)
            if party then partySize = #party.Members end
        end
    end

    -- 9. Add to queue
    local entry = {
        Player    = player,
        UserId    = player.UserId,
        Username  = player.DisplayName,
        QueueType = queueType,
        JoinTime  = now,
        MMR       = mmr,
        PartyId   = partyId or nil,
        PartySize = partySize,
    }
    table.insert(_queues[queueType], entry)

    -- 10. Notify client
    local modeSize = mode and mode.TotalPlayers or 2
    statusRE:FireClient(player, {
        Status        = "Searching",
        QueueType     = queueType,
        Position      = #_queues[queueType],
        QueueSize     = #_queues[queueType],
        TotalNeeded   = modeSize,
        EstimatedWait = QueueManager.getEstimatedWait(player),
        JoinTime      = now,
        MMR           = mmr,
    })

    notifyRE:FireClient(player, {
        Title = "Queue Joined",
        Body  = "Searching for a " .. getQueueLabel(queueType) .. " match...",
        Icon  = "🏏",
        Color = Color3.fromRGB(52, 200, 90),
    })

    SignalBus:Fire(Enums.Signal.QueueJoined, player, queueType)
    print(("[QueueManager] %s joined %s queue (Size: %d, MMR: %d)"):format(
        player.Name, queueType, #_queues[queueType], mmr))

    -- Phase 8: Analytics
    local am = _G.AnalyticsManager
    if am then am.track("QueueJoined", player) end

    -- Dev / Solo Test: Only auto-start practice vs CPU if explicitly enabled in GameConfig
    if GameConfig.CRICKET.AUTO_SOLO_TEST == true then
        task.delay(2, function()
            if QueueManager.getPlayerQueue(player) then
                QueueManager.leaveQueue(player)
                local cgs = _G.CricketGameplayService
                if cgs and cgs.startSoloTest then
                    print("[QueueManager] AUTO_SOLO_TEST enabled — auto-starting practice vs CPU!")
                    cgs.startSoloTest(player)
                end
            end
        end)
    end

    return true
end

--- Remove a player from queue (by request or matchmaking)
---@param player Player
---@param queueType string? (optional, will search all if nil)
---@return boolean removed
function QueueManager.leaveQueue(player: Player, queueType: string?): boolean
    local targetQueueType = queueType or QueueManager.getPlayerQueue(player)
    if not targetQueueType or not _queues[targetQueueType] then
        return false
    end

    local queue = _queues[targetQueueType]
    local foundIndex = nil
    for i, entry in ipairs(queue) do
        if entry.Player == player then
            foundIndex = i
            break
        end
    end

    if foundIndex then
        table.remove(queue, foundIndex)

        local psm = getPSM()
        if psm and psm.getState(player) == Enums.PlayerState.InQueue then
            psm.resetToIdle(player)
        end

        statusRE:FireClient(player, {
            Status    = "Idle",
            QueueType = nil,
            Position  = 0,
        })

        SignalBus:Fire(Enums.Signal.QueueLeft, player, targetQueueType)
        print(("[QueueManager] %s left %s queue"):format(player.Name, targetQueueType))
        return true
    end

    return false
end

--- Remove player completely on disconnect / match state change
---@param player Player
function QueueManager.cleanup(player: Player)
    _lastQueueAction[player] = nil
    QueueManager.leaveQueue(player)
end

-- ─── Networking & Events Wiring ───────────────────────────────────────────────

joinRE.OnServerEvent:Connect(function(player: Player, payload: any)
    -- Payload can be a string (queueType) or table { QueueType, PartyId }
    local queueType = typeof(payload) == "table" and payload.QueueType or tostring(payload)
    local partyId   = typeof(payload) == "table" and payload.PartyId or nil

    local ok, err = QueueManager.joinQueue(player, queueType, false, partyId)
    if not ok and err then
        notifyRE:FireClient(player, {
            Title = "Queue Error",
            Body  = err,
            Icon  = "⚠️",
            Color = Color3.fromRGB(220, 60, 60),
        })
    end
end)

leaveRE.OnServerEvent:Connect(function(player: Player)
    local removed = QueueManager.leaveQueue(player)
    if removed then
        notifyRE:FireClient(player, {
            Title = "Queue Cancelled",
            Body  = "You left the matchmaking queue.",
            Icon  = "ℹ️",
            Color = Color3.fromRGB(180, 180, 180),
        })
    end
end)

Players.PlayerRemoving:Connect(function(player: Player)
    QueueManager.cleanup(player)
end)

-- Reset state on PlayerStateChanged if changed away from InQueue externally
SignalBus:Connect(Enums.Signal.PlayerStateChanged, function(player: Player, newState: string)
    if newState ~= Enums.PlayerState.InQueue then
        local inQueue = QueueManager.getPlayerQueue(player)
        if inQueue then
            local q = _queues[inQueue]
            for i, entry in ipairs(q) do
                if entry.Player == player then
                    table.remove(q, i)
                    break
                end
            end
        end
    end
end)

-- ─── Self-Register ────────────────────────────────────────────────────────────
_G.QueueManager = QueueManager

print("[QueueManager] Online. Active queues: Ranked, Team2v2, Team3v3. (Casual: REMOVED)")
