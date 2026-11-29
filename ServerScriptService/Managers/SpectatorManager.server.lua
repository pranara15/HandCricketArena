--[[
    SpectatorManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 2B + Phase 7: Spectator Architecture & Session Manager.

    WHY THIS MODULE EXISTS:
      Manages players joining or leaving matches as spectators. Provides
      camera target cycling so spectators can switch between active player
      perspectives in live matches.

    PHASE 7 ADDITIONS:
      • Privacy validation: private matches cannot be spectated
      • Max spectator cap per match (configurable)
      • SpectatorCycleRequest remote: cycle camera target forward/back
      • SpectatorTargetSync: tell client which player index to follow
      • Match-end cleanup: remove all spectators when a match ends

    HOW IT CONNECTS:
      RemoteService (SpectateAction) ──> SpectatorManager (this file)
      RemoteService (SpectatorCycleRequest) ──> SpectatorManager
                                             └─ uses PlayerStateManager & SignalBus

    Location in Studio: ServerScriptService > Managers > SpectatorManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local SPEC_CFG = GameConfig.SPECTATOR or {
    MAX_SPECTATORS_PER_MATCH = 10,
    SPECTATABLE_MODES        = { RANKED_1V1 = true, TEAM_2V2 = true, TEAM_3V3 = true },
}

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

local spectateActionRE  = getEvent(Enums.RemoteEvent.SpectateAction or "SpectateAction")
local spectCycleRE      = getEvent(Enums.RemoteEvent.SpectatorCycleRequest or "SpectatorCycleRequest")
local spectTargetSyncRE = getEvent(Enums.RemoteEvent.SpectatorTargetSync or "SpectatorTargetSync")
local notifyRE          = getEvent(Enums.RemoteEvent.NotificationPush or "NotificationPush")

-- Helper managers
local function getPSM()
    return _G.PlayerStateManager
end

-- ─── State ────────────────────────────────────────────────────────────────────
-- Spectator sessions: _matchSpectators[matchId] = { Player }
local _matchSpectators: { [string]: { Player } }    = {}
-- _playerSpectatingMatch[player] = matchId
local _playerSpectatingMatch: { [Player]: string }  = {}
-- Camera target index per spectator: _spectatorTargetIndex[player] = index
local _spectatorTargetIndex: { [Player]: number }   = {}
-- Match player lists populated by MatchManager via setMatchPlayers
local _matchPlayers: { [string]: { Player } }       = {}
-- Private match flags
local _privateMatches: { [string]: boolean }        = {}

-- ─── Public API ───────────────────────────────────────────────────────────────
local SpectatorManager = {}

--- Register players participating in a match (called by MatchManager).
---@param matchId string
---@param playerList { Player }
---@param isPrivate boolean
function SpectatorManager.setMatchPlayers(matchId: string, playerList: { Player }, isPrivate: boolean)
    _matchPlayers[matchId]   = playerList
    _privateMatches[matchId] = isPrivate == true
end

--- Check if a match is spectatable.
---@param matchId string
---@param mode string?
---@return boolean, string?
function SpectatorManager.isMatchSpectable(matchId: string, mode: string?): (boolean, string?)
    if _privateMatches[matchId] then
        return false, "This match is private"
    end
    if mode then
        local allowed = SPEC_CFG.SPECTATABLE_MODES and SPEC_CFG.SPECTATABLE_MODES[mode]
        if allowed == false then
            return false, "This match mode cannot be spectated"
        end
    end
    return true, nil
end

--- Add a spectator to a match session.
---@param player Player
---@param matchId string
---@param mode string?
---@return boolean, string?
function SpectatorManager.addSpectator(player: Player, matchId: string, mode: string?): (boolean, string?)
    -- Privacy / mode check
    local ok, err = SpectatorManager.isMatchSpectable(matchId, mode)
    if not ok then
        notifyRE:FireClient(player, { Title = "Cannot Spectate", Body = err or "This match cannot be spectated.", Icon = "❌" })
        return false, err
    end

    -- Max spectator cap
    if not _matchSpectators[matchId] then _matchSpectators[matchId] = {} end
    if #_matchSpectators[matchId] >= (SPEC_CFG.MAX_SPECTATORS_PER_MATCH or 10) then
        notifyRE:FireClient(player, { Title = "Spectator Slot Full", Body = "This match has reached its spectator limit.", Icon = "❌" })
        return false, "Spectator slot full"
    end

    -- Remove from previous session if any
    if _playerSpectatingMatch[player] then
        SpectatorManager.removeSpectator(player)
    end

    table.insert(_matchSpectators[matchId], player)
    _playerSpectatingMatch[player] = matchId
    _spectatorTargetIndex[player]  = 1

    local psm = getPSM()
    if psm then psm.setState(player, Enums.PlayerState.Spectating) end

    -- Send initial target info
    SpectatorManager.syncTargetToClient(player, matchId)

    SignalBus:Fire(Enums.Signal.SpectatorUpdated, matchId, _matchSpectators[matchId])
    print(("[SpectatorManager] %s started spectating match %s"):format(player.Name, matchId))
    return true, nil
end

--- Remove a spectator from their active match session.
---@param player Player
function SpectatorManager.removeSpectator(player: Player)
    local matchId = _playerSpectatingMatch[player]
    if not matchId then return end

    _playerSpectatingMatch[player] = nil
    _spectatorTargetIndex[player]  = nil

    local list = _matchSpectators[matchId]
    if list then
        for i, p in ipairs(list) do
            if p == player then table.remove(list, i) break end
        end
        if #list == 0 then _matchSpectators[matchId] = nil end
    end

    local psm = getPSM()
    if psm then psm.resetToIdle(player) end

    SignalBus:Fire(Enums.Signal.SpectatorUpdated, matchId, list or {})
    print(("[SpectatorManager] %s stopped spectating match %s"):format(player.Name, matchId))
end

--- Cycle the spectator's camera target forward or backward.
---@param player Player
---@param direction number  +1 = next, -1 = previous
function SpectatorManager.cycleTarget(player: Player, direction: number)
    local matchId = _playerSpectatingMatch[player]
    if not matchId then return end
    local players = _matchPlayers[matchId]
    if not players or #players == 0 then return end

    local currentIdx = _spectatorTargetIndex[player] or 1
    local newIdx = ((currentIdx - 1 + direction) % #players) + 1
    _spectatorTargetIndex[player] = newIdx
    SpectatorManager.syncTargetToClient(player, matchId)
end

--- Push current camera target data to client.
---@param player Player
---@param matchId string
function SpectatorManager.syncTargetToClient(player: Player, matchId: string)
    local players = _matchPlayers[matchId]
    if not players or #players == 0 then return end
    local idx = math.clamp(_spectatorTargetIndex[player] or 1, 1, #players)
    local target = players[idx]
    if not target then return end
    spectTargetSyncRE:FireClient(player, {
        TargetUserId = target.UserId,
        TargetName   = target.DisplayName,
        TargetIndex  = idx,
        TotalTargets = #players,
    })
end

--- Clean up all spectators when a match ends (called by MatchManager).
---@param matchId string
function SpectatorManager.onMatchEnd(matchId: string)
    local list = _matchSpectators[matchId]
    if list then
        for _, spectator in ipairs(list) do
            _playerSpectatingMatch[spectator] = nil
            _spectatorTargetIndex[spectator]  = nil
            local psm = getPSM()
            if psm then psm.resetToIdle(spectator) end
            notifyRE:FireClient(spectator, { Title = "Match Ended", Body = "The match you were spectating has ended.", Icon = "🏁" })
        end
        _matchSpectators[matchId] = nil
    end
    _matchPlayers[matchId]   = nil
    _privateMatches[matchId] = nil
end

--- Get active spectators for a match.
---@param matchId string
---@return table {Player}
function SpectatorManager.getSpectators(matchId: string): table
    return _matchSpectators[matchId] or {}
end

--- Get spectator count for a match.
---@param matchId string
---@return number
function SpectatorManager.getSpectatorCount(matchId: string): number
    return _matchSpectators[matchId] and #_matchSpectators[matchId] or 0
end

-- ─── Remote Handling ─────────────────────────────────────────────────────────

spectateActionRE.OnServerEvent:Connect(function(player: Player, payload: any)
    if typeof(payload) ~= "table" then return end
    local action  = payload.Action
    local matchId = payload.MatchId
    local mode    = payload.Mode

    if action == "Join" and typeof(matchId) == "string" then
        SpectatorManager.addSpectator(player, matchId, mode)
    elseif action == "Leave" then
        SpectatorManager.removeSpectator(player)
    end
end)

-- Phase 7: Camera cycle requests from client
spectCycleRE.OnServerEvent:Connect(function(player: Player, payload: any)
    if typeof(payload) ~= "table" then return end
    local dir = payload.Direction
    if dir ~= 1 and dir ~= -1 then return end
    SpectatorManager.cycleTarget(player, dir)
end)

Players.PlayerRemoving:Connect(function(player: Player)
    SpectatorManager.removeSpectator(player)
end)

-- ─── Self Register ───────────────────────────────────────────────────────────
_G.SpectatorManager = SpectatorManager

print("[SpectatorManager] Online. Spectator session manager ready (Phase 7).")
