--[[
    AnimationStateManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 3: Lightweight animation intent broadcaster.

    WHY THIS MODULE EXISTS:
      CricketGameplayService knows WHAT animation to play and ON WHOM,
      but animation playback must happen on the client side where the
      humanoid lives. This manager receives animation requests and fans
      them out to all clients in a match via the PlayerAnimUpdate remote.

      Keeping this separate from CricketGameplayService maintains the
      single-responsibility principle and makes it easy to add animation
      queueing, cooldowns, or blending in the future.

    HOW IT CONNECTS:
      CricketGameplayService → AnimationStateManager.broadcast()
          └─► PlayerAnimUpdate RemoteEvent → AnimationController (Client)

    Location in Studio: ServerScriptService > Managers > AnimationStateManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared  = ReplicatedStorage:WaitForChild("Shared")
local Enums   = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local Remotes    = ReplicatedStorage:WaitForChild("Remotes", 20)
local Events     = Remotes:WaitForChild("Events", 10)
local animUpRE   = Events:WaitForChild(Enums.RemoteEvent.PlayerAnimUpdate, 10) :: RemoteEvent

-- Cooldown to prevent animation spam (seconds)
local ANIM_COOLDOWN = 0.4
-- _lastAnim[player][animType] = clock()
local _lastAnim: { [Player]: { [string]: number } } = {}

Players.PlayerRemoving:Connect(function(player)
    _lastAnim[player] = nil
end)

-- ─── Public API ───────────────────────────────────────────────────────────────
local AnimationStateManager = {}

--- Broadcast an animation instruction to all players in a list.
--- Safe to call with nil players; they are silently skipped.
---@param targets      {Player}   — players who should see the animation
---@param targetPlayer Player     — the character to animate
---@param animType     string     — Enums.AnimationType value
---@param force        boolean?   — bypass cooldown (for important moments)
function AnimationStateManager.broadcast(
    targets:       { Player },
    targetPlayer:  Player,
    animType:      string,
    force:         boolean?
)
    -- Cooldown guard on the source player
    if not force then
        local now = os.clock()
        _lastAnim[targetPlayer] = _lastAnim[targetPlayer] or {}
        local lastTime = _lastAnim[targetPlayer][animType] or 0
        if now - lastTime < ANIM_COOLDOWN then return end
        _lastAnim[targetPlayer][animType] = now
    end

    local payload = {
        TargetPlayer = targetPlayer.Name,
        AnimType     = animType,
    }

    for _, player in ipairs(targets) do
        if player and player.Parent then
            animUpRE:FireClient(player, payload)
        end
    end
end

--- Convenience: broadcast to a single player's client
---@param recipient    Player  — who receives the remote
---@param targetPlayer Player  — whose character to animate
---@param animType     string
function AnimationStateManager.broadcastTo(recipient: Player, targetPlayer: Player, animType: string)
    if recipient and recipient.Parent then
        animUpRE:FireClient(recipient, {
            TargetPlayer = targetPlayer.Name,
            AnimType     = animType,
        })
    end
end

-- Self-register
_G.AnimationStateManager = AnimationStateManager

print("[AnimationStateManager] Online. Animation broadcast system ready.")
