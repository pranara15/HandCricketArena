--[[
    PartyManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4 + Phase 5: Modular Party Management System for Hand Cricket Arena.

    WHY THIS MODULE EXISTS:
      Manages party creation, inviting friends, accepting/declining invites,
      party leader transfers, leaving parties, and disbanding parties. Ensures
      party members queue together as a unit in multiplayer game modes.

    HOW IT CONNECTS:
      RemoteService (PartyAction) ──> PartyManager (this file)
                                           ├─ uses PlayerStateManager
                                           └─ read by QueueManager

    Location in Studio: ServerScriptService > Managers > PartyManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

-- ─── Remotes ──────────────────────────────────────────────────────────────────
local Remotes       = ReplicatedStorage:WaitForChild("Remotes", 20)
local Events        = Remotes:WaitForChild("Events", 10)
local partyActionRE = Events:WaitForChild(Enums.RemoteEvent.PartyAction, 10) :: RemoteEvent
local notifyRE      = Events:WaitForChild(Enums.RemoteEvent.NotificationPush, 10) :: RemoteEvent

-- Active Parties storage: _parties[partyId] = { PartyId, Leader = player, Members = {player, ...} }
local _parties: { [string]: table } = {}

-- Player to Party mapping: _playerParty[player] = partyId
local _playerParty: { [Player]: string } = {}

-- Pending Party Invites: _invites[targetPlayer] = { From = senderPlayer, PartyId = string, Expire = number }
local _invites: { [Player]: table } = {}

-- Phase 5: Party ready states: _readyState[partyId] = { [player]: boolean }
local _readyState: { [string]: { [Player]: boolean } } = {}

-- ─── Helper Functions ─────────────────────────────────────────────────────────

local function generatePartyId(): string
    return "P_" .. tostring(os.clock()):gsub("%.", "") .. "_" .. tostring(math.random(100, 999))
end

-- ─── Public API ───────────────────────────────────────────────────────────────
local PartyManager = {}

--- Create a new party for a player
---@param leader Player
---@return table partyData
function PartyManager.createParty(leader: Player): table
    if _playerParty[leader] then
        PartyManager.leaveParty(leader)
    end

    local partyId = generatePartyId()
    local party = {
        PartyId   = partyId,
        Leader    = leader,
        Members   = { leader },
        CreatedAt = os.clock(),
        MaxSize   = GameConfig.PARTY.MAX_PARTY_SIZE or 3,  -- Phase 5: default max = 3
    }

    _parties[partyId]     = party
    _playerParty[leader]  = partyId
    _readyState[partyId]  = {}  -- Phase 5: initialize ready state

    SignalBus:Fire(Enums.Signal.PartyUpdated, party)
    print(("[PartyManager] Created party %s for leader %s"):format(partyId, leader.Name))
    return party
end

--- Get party details for a player
---@param player Player
---@return table?
function PartyManager.getPartyData(player: Player): table?
    local partyId = _playerParty[player]
    if not partyId then return nil end
    local party = _parties[partyId]
    if not party then return nil end

    local memberNames = {}
    for i, m in ipairs(party.Members) do
        table.insert(memberNames, m.DisplayName)
    end

    return {
        PartyId    = party.PartyId,
        LeaderName = party.Leader and party.Leader.DisplayName or "Leader",
        IsLeader   = (party.Leader == player),
        Members    = memberNames,
        MemberCount= #party.Members,
        MaxSize    = party.MaxSize or 3,
        ReadyState = _readyState[party.PartyId] and (function()
            local rs = {}
            for p, ready in pairs(_readyState[party.PartyId]) do
                rs[p.DisplayName] = ready
            end
            return rs
        end)() or {},
    }
end

--- Invite a target player to join leader's party
---@param sender Player
---@param targetPlayer Player
---@return boolean success, string? errorMsg
function PartyManager.invitePlayer(sender: Player, targetPlayer: Player): (boolean, string?)
    if sender == targetPlayer then return false, "Cannot invite yourself" end
    if not targetPlayer or not targetPlayer.Parent then return false, "Player not found" end

    local partyId = _playerParty[sender]
    if not partyId then
        local party = PartyManager.createParty(sender)
        partyId = party.PartyId
    end

    local party = _parties[partyId]
    if not party then return false, "Party error" end

    if party.Leader ~= sender then
        return false, "Only party leader can invite"
    end

    if #party.Members >= (GameConfig.PARTY.MAX_PARTY_SIZE or 3) then
        return false, "Party is full"
    end

    _invites[targetPlayer] = {
        From    = sender,
        PartyId = partyId,
        Expire  = os.clock() + (GameConfig.PARTY.INVITE_TIMEOUT or 15),
    }

    notifyRE:FireClient(targetPlayer, {
        Title = "Party Invite",
        Body  = sender.DisplayName .. " invited you to join their party!",
        Icon  = "👥",
        Color = Color3.fromRGB(80, 160, 255),
    })

    notifyRE:FireClient(sender, {
        Title = "Invite Sent",
        Body  = "Party invite sent to " .. targetPlayer.DisplayName,
        Icon  = "📩",
    })

    print(("[PartyManager] %s invited %s to party %s"):format(sender.Name, targetPlayer.Name, partyId))
    return true
end

--- Accept a pending party invite
---@param player Player
---@return boolean success
function PartyManager.acceptInvite(player: Player): boolean
    local invite = _invites[player]
    if not invite or os.clock() > invite.Expire then
        _invites[player] = nil
        return false
    end

    _invites[player] = nil
    local party = _parties[invite.PartyId]
    if not party then return false end

    if #party.Members >= (GameConfig.PARTY.MAX_PARTY_SIZE or 3) then
        return false
    end

    table.insert(party.Members, player)
    _playerParty[player] = party.PartyId
    _readyState[party.PartyId][player] = false  -- Phase 5: new member not ready

    SignalBus:Fire(Enums.Signal.PartyUpdated, party)
    print(("[PartyManager] %s joined party %s"):format(player.Name, party.PartyId))
    return true
end

--- Leave active party
---@param player Player
function PartyManager.leaveParty(player: Player)
    local partyId = _playerParty[player]
    if not partyId then return end

    local party = _parties[partyId]
    _playerParty[player] = nil

    if party then
        for i, m in ipairs(party.Members) do
            if m == player then
                table.remove(party.Members, i)
                break
            end
        end

        if #party.Members == 0 then
            _parties[partyId]   = nil
            _readyState[partyId] = nil  -- Phase 5: cleanup ready state
        elseif party.Leader == player then
            party.Leader = party.Members[1] -- Promote next member to leader
        end

        SignalBus:Fire(Enums.Signal.PartyUpdated, party)
    end

    print(("[PartyManager] %s left party %s"):format(player.Name, partyId))
end

-- ─── Remote Handling ─────────────────────────────────────────────────────────

partyActionRE.OnServerEvent:Connect(function(player: Player, payload: any)
    if typeof(payload) ~= "table" then return end
    local action = payload.Action

    if action == "Invite" and payload.TargetUserId then
        local target = Players:GetPlayerByUserId(payload.TargetUserId)
        if target then
            PartyManager.invitePlayer(player, target)
        end
    elseif action == "Accept" then
        PartyManager.acceptInvite(player)
    elseif action == "Leave" then
        PartyManager.leaveParty(player)
    elseif action == "Disband" then
        -- Phase 5: Leader can disband party
        local partyId = _playerParty[player]
        if partyId then
            local party = _parties[partyId]
            if party and party.Leader == player then
                local members = {table.unpack(party.Members)}
                for _, m in ipairs(members) do
                    PartyManager.leaveParty(m)
                end
            end
        end
    elseif action == "Ready" then
        -- Phase 5: Toggle ready state in team lobby
        local partyId = _playerParty[player]
        if partyId and _readyState[partyId] then
            _readyState[partyId][player] = not (_readyState[partyId][player])
            SignalBus:Fire(Enums.Signal.TeamReadyChanged, partyId, player, _readyState[partyId][player])
        end
    elseif action == "QueueParty" and payload.QueueType then
        -- Phase 5: Queue entire party together
        local partyId = _playerParty[player]
        if partyId then
            local ok, err = PartyManager.queueParty(partyId, payload.QueueType, player)
            if not ok and err then
                local notifyR = Events:FindFirstChild("NotificationPush") :: RemoteEvent?
                if notifyR then
                    notifyR:FireClient(player, { Title="Party Queue Error", Body=err, Icon="⚠️" })
                end
            end
        end
    end
end)

--- Phase 5: Get raw party record by partyId (used by QueueManager).
---@param partyId string
---@return table?
function PartyManager.getPartyRecord(partyId: string): table?
    return _parties[partyId]
end

--- Phase 5: Set ready state for a player in team lobby.
---@param player Player
---@param ready boolean
function PartyManager.setReady(player: Player, ready: boolean)
    local partyId = _playerParty[player]
    if partyId and _readyState[partyId] then
        _readyState[partyId][player] = ready
    end
end

--- Phase 5: Check if all party members are ready.
---@param partyId string
---@return boolean
function PartyManager.isPartyReady(partyId: string): boolean
    local party = _parties[partyId]
    local rs    = _readyState[partyId]
    if not party or not rs then return false end
    for _, m in ipairs(party.Members) do
        if not rs[m] then return false end
    end
    return true
end

--- Phase 5: Queue all party members together into a queue.
---@param partyId string
---@param queueType string
---@param requestingPlayer Player  — must be the party leader
---@return boolean success, string? error
function PartyManager.queueParty(partyId: string, queueType: string, requestingPlayer: Player): (boolean, string?)
    local party = _parties[partyId]
    if not party then return false, "Party not found" end
    if party.Leader ~= requestingPlayer then return false, "Only leader can queue the party" end

    local qm = _G.QueueManager
    if not qm then return false, "QueueManager not available" end

    -- Queue each member with the shared partyId
    local queued = {}
    for _, member in ipairs(party.Members) do
        local ok, err = qm.joinQueue(member, queueType, true, partyId)
        if ok then
            table.insert(queued, member)
        else
            -- Rollback already-queued members
            for _, qp in ipairs(queued) do qm.leaveQueue(qp, queueType) end
            return false, err or "One or more members could not join queue"
        end
    end

    print(("[PartyManager] Party %s queued for %s (%d members)"):format(partyId, queueType, #queued))
    return true
end

Players.PlayerRemoving:Connect(function(player: Player)
    _invites[player] = nil
    PartyManager.leaveParty(player)
end)

-- ─── Self Register ───────────────────────────────────────────────────────────
_G.PartyManager = PartyManager

print("[PartyManager] Online. Party management system ready.")
