local target = game.ServerScriptService.Managers.SpinWheelManager
if not target then
    local parent = game.ServerScriptService.Managers
    target = Instance.new("Script")
    target.Name = "SpinWheelManager"
    target.Parent = parent
end
target.Source = [====[
--[[
    SpinWheelManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Server-authoritative Lucky Spin wheel reward engine.

    RESPONSIBILITIES:
      • Server-side cooldown tracking (24h free spin timer via os.time())
      • Anti-exploit weighted slot rolling (client never decides outcome)
      • Duplicate cosmetic conversion into Coins (anti-inventory corruption)
      • Delivers Coins, XP, Emotes, Titles, and Cosmetics securely
      • Syncs state with ProfileManager & fires progression events

    Location in Studio: ServerScriptService > Managers > SpinWheelManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local SpinWheelManager = {}

local CFG_SPIN = GameConfig.LUCKY_SPIN
local _spinningPlayers: { [number]: boolean } = {} -- userId -> in-progress spin lock

-- ─── Helper: Roll Weighted Slot ───────────────────────────────────────────────
local function rollSlot(): table
    local slots = CFG_SPIN.SLOTS
    local totalWeight = 0
    for _, slot in ipairs(slots) do
        totalWeight += (slot.Weight or 1)
    end

    local roll = math.random(1, totalWeight)
    local current = 0
    for _, slot in ipairs(slots) do
        current += (slot.Weight or 1)
        if roll <= current then
            return slot
        end
    end

    return slots[1]
end

-- ─── Public API ───────────────────────────────────────────────────────────────

--- Returns the current spin eligibility, next free spin timestamp, and slot definitions.
function SpinWheelManager.getSpinStatus(player: Player): table
    local pm = _G.ProfileManager
    if not pm then
        return { CanFreeSpin = false, NextFreeSpinTimestamp = 0, RemainingSeconds = 0, SpinTokens = 0, Slots = CFG_SPIN.SLOTS }
    end

    local profile = pm.getProfile(player)
    if not profile or not profile.SpinData then
        return { CanFreeSpin = true, NextFreeSpinTimestamp = 0, RemainingSeconds = 0, SpinTokens = 0, Slots = CFG_SPIN.SLOTS }
    end

    local now = os.time()
    local lastSpin = profile.SpinData.LastFreeSpinTimestamp or 0
    local cooldown = CFG_SPIN.COOLDOWN_SECONDS or 86400
    local nextSpin = lastSpin + cooldown
    local remaining = math.max(0, nextSpin - now)
    local canFreeSpin = (remaining == 0)

    return {
        CanFreeSpin           = canFreeSpin,
        NextFreeSpinTimestamp = nextSpin,
        RemainingSeconds      = remaining,
        SpinTokens            = profile.SpinData.SpinTokens or 0,
        TotalSpins            = profile.SpinData.TotalSpins or 0,
        Slots                 = CFG_SPIN.SLOTS,
    }
end

--- Server-authoritative spin execution.
function SpinWheelManager.spinWheel(player: Player): table
    local userId = player.UserId
    if _spinningPlayers[userId] then
        return { Success = false, Error = "Spin already in progress. Please wait." }
    end

    local pm  = _G.ProfileManager
    local eco = _G.EconomyManager
    local lvl = _G.LevelManager
    local inv = _G.InventoryManager

    if not pm or not eco or not lvl or not inv then
        return { Success = false, Error = "Server systems initializing. Please try again." }
    end

    local profile = pm.getProfile(player)
    if not profile or not profile.SpinData then
        return { Success = false, Error = "Profile not found." }
    end

    -- Check cooldown & tokens
    local status = SpinWheelManager.getSpinStatus(player)
    local useToken = false

    if not status.CanFreeSpin then
        if (profile.SpinData.SpinTokens or 0) > 0 then
            useToken = true
        else
            return {
                Success          = false,
                Error            = ("Free spin on cooldown. Next free spin in %d minutes."):format(math.ceil(status.RemainingSeconds / 60)),
                RemainingSeconds = status.RemainingSeconds,
            }
        end
    end

    -- Acquire spin lock
    _spinningPlayers[userId] = true

    -- Roll winning slot server-side
    local winningSlot = rollSlot()
    local now = os.time()

    -- Consume cooldown or token
    if useToken then
        profile.SpinData.SpinTokens = math.max(0, (profile.SpinData.SpinTokens or 0) - 1)
    else
        profile.SpinData.LastFreeSpinTimestamp = now
    end
    profile.SpinData.TotalSpins = (profile.SpinData.TotalSpins or 0) + 1

    -- Deliver reward
    local convertedToCoins = false
    local coinAmountGranted = 0

    if winningSlot.Type == "Coins" then
        eco.grantCoins(player, winningSlot.Amount, "Lucky Spin: " .. winningSlot.Name)
        coinAmountGranted = winningSlot.Amount

    elseif winningSlot.Type == "XP" then
        lvl.grantXP(player, winningSlot.Amount, "Lucky Spin: " .. winningSlot.Name)

    elseif winningSlot.Type == "Cosmetic" or winningSlot.Type == "Emote" or winningSlot.Type == "Title" then
        local itemId = winningSlot.Id
        if profile.OwnedCosmetics and profile.OwnedCosmetics[itemId] then
            -- Duplicate item: convert to Coins to avoid inventory duplication
            convertedToCoins = true
            coinAmountGranted = CFG_SPIN.DUPLICATE_COIN_VALUE or 250
            eco.grantCoins(player, coinAmountGranted, "Lucky Spin (Duplicate Convert): " .. winningSlot.Name)
            print(("[SpinWheelManager] %s rolled duplicate '%s' — converted to %d Coins"):format(
                player.Name, itemId, coinAmountGranted))
        else
            inv.grantItem(player, itemId)
        end
    end

    -- Release spin lock
    _spinningPlayers[userId] = nil

    -- Push profile changes to client
    pm.pushProfileToClient(player)

    local nextTimestamp = profile.SpinData.LastFreeSpinTimestamp + (CFG_SPIN.COOLDOWN_SECONDS or 86400)

    print(("[SpinWheelManager] %s spun wheel: Slot %d (%s) | ConvertedCoins: %s"):format(
        player.Name, winningSlot.Index, winningSlot.Name, tostring(convertedToCoins)))

    return {
        Success               = true,
        SlotIndex             = winningSlot.Index,
        Reward                = winningSlot,
        ConvertedToCoins      = convertedToCoins,
        ConvertedCoinsAmount  = coinAmountGranted,
        NextFreeSpinTimestamp = nextTimestamp,
    }
end

-- ─── Wire Remote Functions ────────────────────────────────────────────────────
local function wireRemotes()
    local remotes   = ReplicatedStorage:WaitForChild("Remotes", 15)
    local functions = remotes:WaitForChild("Functions", 10)

    local getStatusRF = functions:WaitForChild(Enums.RemoteFunction.GetSpinStatus) :: RemoteFunction
    getStatusRF.OnServerInvoke = function(player: Player)
        return SpinWheelManager.getSpinStatus(player)
    end

    local spinRF = functions:WaitForChild(Enums.RemoteFunction.SpinWheel) :: RemoteFunction
    spinRF.OnServerInvoke = function(player: Player)
        return SpinWheelManager.spinWheel(player)
    end
end

task.spawn(wireRemotes)

-- Clean up locks on player leave
Players.PlayerRemoving:Connect(function(player: Player)
    _spinningPlayers[player.UserId] = nil
end)

-- Self-register in _G
_G["SpinWheelManager"] = SpinWheelManager

print("[SpinWheelManager] Initialized. Server-authoritative wheel active.")
return SpinWheelManager

]====]
return "Synced SpinWheelManager"
