--[[
    EconomyManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4: Server-authoritative coin currency manager.

    RESPONSIBILITIES:
      • Grant & deduct coins securely on the server
      • Validates coin transaction inputs (anti-exploit)
      • Pushes profile updates to client
      • Emits progression notifications on coin earnings

    Location in Studio: ServerScriptService > Managers > EconomyManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Enums  = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local EconomyManager = {}

function EconomyManager.getCoins(player: Player): number
    local pm = _G.ProfileManager
    if not pm then return 0 end
    local profile = pm.getProfile(player)
    return profile and profile.Coins or 0
end

function EconomyManager.grantCoins(player: Player, amount: number, reason: string?): boolean
    if amount <= 0 then return false end

    local pm = _G.ProfileManager
    if not pm then return false end

    local profile = pm.getProfile(player)
    if not profile then return false end

    profile.Coins = math.floor(profile.Coins + amount)

    print(("[EconomyManager] Granted %d coins to %s (Reason: %s) | New Balance: %d"):format(
        amount, player.Name, reason or "Reward", profile.Coins))

    pm.pushProfileToClient(player)

    -- Push notification to client
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes then
        local events = remotes:FindFirstChild("Events")
        if events then
            local re = events:FindFirstChild(Enums.RemoteEvent.NotifyProgression) :: RemoteEvent?
            if re then
                re:FireClient(player, {
                    Title = "+" .. tostring(amount) .. " Coins! 🪙",
                    Body  = reason or "Coins Earned",
                    Icon  = "🪙",
                    Duration = 3,
                    Color = Color3.fromRGB(255, 215, 0),
                })
            end
        end
    end

    return true
end

function EconomyManager.deductCoins(player: Player, amount: number, reason: string?): boolean
    if amount <= 0 then return false end

    local pm = _G.ProfileManager
    if not pm then return false end

    local profile = pm.getProfile(player)
    if not profile or profile.Coins < amount then
        return false -- Insufficient funds
    end

    profile.Coins = math.floor(profile.Coins - amount)

    print(("[EconomyManager] Deducted %d coins from %s (Reason: %s) | New Balance: %d"):format(
        amount, player.Name, reason or "Purchase", profile.Coins))

    pm.pushProfileToClient(player)
    return true
end

-- Self-register into _G
_G["EconomyManager"] = EconomyManager

print("[EconomyManager] Initialized.")
return EconomyManager
