--[[
    PlayerStateManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Authoritative per-player state tracking for Phase 2.

    WHY THIS MODULE EXISTS:
      Player state (Idle, InQueue, MatchFound, etc.) is a cross-cutting
      concern read and written by QueueManager, MatchmakingService, and
      InteractionSystem. Centralising it here prevents race conditions
      and ensures exactly one place can change or read a player's state.

    HOW IT CONNECTS:
      QueueManager / MatchmakingService
          ↓  call setState() / getState()
      PlayerStateManager  (this file)
          ↓  fires PlayerStateSync  RemoteEvent  → Client
          ↓  fires SignalBus "PlayerStateChanged" → Server listeners

    States are defined in Enums.PlayerState.
    The server is the sole authority; clients ONLY receive state via
    the PlayerStateSync RemoteEvent and must never trust their own
    locally-stored state for security decisions.

    Location in Studio: ServerScriptService > Managers > PlayerStateManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local Players            = game:GetService("Players")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

-- Wait for Remotes created by RemoteService
local Remotes     = ReplicatedStorage:WaitForChild("Remotes", 20)
local Events      = Remotes:WaitForChild("Events", 10)
local stateSyncRE = Events:WaitForChild(Enums.RemoteEvent.PlayerStateSync, 10) :: RemoteEvent

-- ─── State Storage ────────────────────────────────────────────────────────────
-- _states[player] = Enums.PlayerState value string
local _states: { [Player]: string } = {}

-- ─── Valid State Transitions ──────────────────────────────────────────────────
-- Defines which target states are reachable from each source state.
-- Prevents impossible/exploit-induced transitions.
local VALID_TRANSITIONS: { [string]: { [string]: boolean } } = {
    [Enums.PlayerState.Idle] = {
        [Enums.PlayerState.ExploringLobby] = true,
        [Enums.PlayerState.ViewingShop]    = true,
        [Enums.PlayerState.Practicing]     = true,
        [Enums.PlayerState.InQueue]        = true,
        [Enums.PlayerState.Spectating]     = true,  -- Spectate a live match from Idle
        [Enums.PlayerState.Disconnected]   = true,
    },
    [Enums.PlayerState.ExploringLobby] = {
        [Enums.PlayerState.Idle]           = true,
        [Enums.PlayerState.InQueue]        = true,
        [Enums.PlayerState.ViewingShop]    = true,
        [Enums.PlayerState.Practicing]     = true,
        [Enums.PlayerState.Spectating]     = true,  -- Spectate from lobby exploration
        [Enums.PlayerState.Disconnected]   = true,
    },
    [Enums.PlayerState.ViewingShop] = {
        [Enums.PlayerState.Idle]           = true,
        [Enums.PlayerState.ExploringLobby] = true,
        [Enums.PlayerState.Disconnected]   = true,
    },
    [Enums.PlayerState.Practicing] = {
        [Enums.PlayerState.Idle]           = true,
        [Enums.PlayerState.ExploringLobby] = true,
        [Enums.PlayerState.Disconnected]   = true,
    },
    [Enums.PlayerState.Spectating] = {
        [Enums.PlayerState.Idle]           = true,  -- Stopped spectating, returned to lobby
        [Enums.PlayerState.ExploringLobby] = true,
        [Enums.PlayerState.InQueue]        = true,  -- Joined queue while in spectate
        [Enums.PlayerState.Disconnected]   = true,
    },
    [Enums.PlayerState.InQueue] = {
        [Enums.PlayerState.Idle]           = true,  -- player cancelled queue
        [Enums.PlayerState.MatchFound]     = true,
        [Enums.PlayerState.Disconnected]   = true,
    },
    [Enums.PlayerState.MatchFound] = {
        [Enums.PlayerState.AcceptingMatch] = true,
        [Enums.PlayerState.InQueue]        = true,  -- opponent declined, re-queued
        [Enums.PlayerState.Idle]           = true,  -- self-declined
        [Enums.PlayerState.Disconnected]   = true,
    },
    [Enums.PlayerState.AcceptingMatch] = {
        [Enums.PlayerState.TeleportPending] = true,
        [Enums.PlayerState.TeamReady]       = true,
        [Enums.PlayerState.InQueue]         = true,  -- opponent declined, re-queued
        [Enums.PlayerState.Idle]            = true,  -- match fully cancelled
        [Enums.PlayerState.Disconnected]    = true,
    },
    [Enums.PlayerState.TeamReady] = {
        [Enums.PlayerState.TeleportPending] = true,
        [Enums.PlayerState.Idle]            = true,
        [Enums.PlayerState.Disconnected]    = true,
    },
    [Enums.PlayerState.TeleportPending] = {
        [Enums.PlayerState.InMatch]        = true,  -- Both accepted, match now running
        [Enums.PlayerState.Idle]           = true,  -- Phase 3 teleport failure fallback
        [Enums.PlayerState.Disconnected]   = true,
    },
    [Enums.PlayerState.InMatch] = {
        [Enums.PlayerState.Idle]           = true,  -- Match ended, returned to lobby
        [Enums.PlayerState.InQueue]        = true,  -- Play Again re-queue
        [Enums.PlayerState.Spectating]     = true,  -- Transitioned to spectator
        [Enums.PlayerState.Disconnected]   = true,
    },
    [Enums.PlayerState.Disconnected] = {
        -- Terminal state — no valid forward transitions
    },
}

-- ─── Public API ───────────────────────────────────────────────────────────────
local PlayerStateManager = {}

--- Return the current state for a player, defaulting to Idle.
---@param player Player
---@return string  Enums.PlayerState value
function PlayerStateManager.getState(player: Player): string
    return _states[player] or Enums.PlayerState.Idle
end

--- Attempt to transition player to newState.
--- Validates the transition table. Fires PlayerStateSync and SignalBus on success.
---@param player   Player
---@param newState string  Must be a valid Enums.PlayerState value
---@return boolean, string?  (success, errorMessage)
function PlayerStateManager.setState(player: Player, newState: string): (boolean, string?)
    -- Guard: player must still be connected
    if not player.Parent then
        return false, "Player not in game"
    end

    local currentState = _states[player] or Enums.PlayerState.Idle

    -- Avoid no-op transitions
    if currentState == newState then
        return true
    end

    -- Validate transition is permitted
    local allowed = VALID_TRANSITIONS[currentState]
    if allowed and not allowed[newState] then
        warn(("[PlayerStateManager] Illegal transition %s → %s for %s"):format(
            currentState, newState, player.Name))
        return false, ("Transition " .. currentState .. " → " .. newState .. " not allowed")
    end

    -- Apply transition
    _states[player] = newState

    -- Sync to the specific client
    stateSyncRE:FireClient(player, newState)

    -- Broadcast to server-side listeners (QueueManager, MatchmakingService, etc.)
    SignalBus:Fire(Enums.Signal.PlayerStateChanged, player, newState)

    return true
end

--- Force-set state without transition validation.
--- Use only for administrative resets or emergency cleanup.
---@param player   Player
---@param newState string
function PlayerStateManager.forceState(player: Player, newState: string)
    _states[player] = newState
    if player.Parent then
        stateSyncRE:FireClient(player, newState)
    end
    SignalBus:Fire(Enums.Signal.PlayerStateChanged, player, newState)
end

--- Shorthand: reset a player to Idle with validated transition.
---@param player Player
function PlayerStateManager.resetToIdle(player: Player)
    PlayerStateManager.setState(player, Enums.PlayerState.Idle)
end

--- Called by LobbyManager on PlayerRemoving.
--- Marks the player as Disconnected, notifies server listeners, then cleans up.
---@param player Player
function PlayerStateManager.cleanup(player: Player)
    _states[player] = Enums.PlayerState.Disconnected
    -- Do NOT fire RemoteEvent — player is already leaving the game
    SignalBus:Fire(Enums.Signal.PlayerStateChanged, player, Enums.PlayerState.Disconnected)
    task.wait()   -- yield one frame so QueueManager can react to the signal first
    _states[player] = nil
end

-- ─── Player Lifecycle ─────────────────────────────────────────────────────────
Players.PlayerAdded:Connect(function(player: Player)
    _states[player] = Enums.PlayerState.Idle
    print("[PlayerStateManager] Tracking player:", player.Name)
end)

Players.PlayerRemoving:Connect(function(player: Player)
    -- LobbyManager also calls cleanup; guard against double-call
    if _states[player] then
        PlayerStateManager.cleanup(player)
    end
end)

-- Initialise for any players already present (Studio play-test join)
for _, player in ipairs(Players:GetPlayers()) do
    _states[player] = _states[player] or Enums.PlayerState.Idle
end

-- ─── Self-register via _G ────────────────────────────────────────────────────
-- Other server scripts access this module through _G.PlayerStateManager
-- rather than require() because server Scripts cannot require other Scripts.
_G.PlayerStateManager = PlayerStateManager

print("[PlayerStateManager] Online. States initialised for",
    #Players:GetPlayers(), "existing player(s).")
