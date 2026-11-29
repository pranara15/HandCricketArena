--[[
    LevelManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4: Player XP progression and level-up system.

    RESPONSIBILITIES:
      • Scalable XP curve calculation
      • Grants XP from match play, wins, achievements, daily rewards
      • Triggers level-ups and fires LevelUp RemoteEvent
      • Easy cap adjustments in GameConfig

    Location in Studio: ServerScriptService > Managers > LevelManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local LevelManager = {}

local BASE_XP        = GameConfig.PROGRESSION.BASE_XP or 100
local CURVE_EXPONENT = GameConfig.PROGRESSION.CURVE_EXPONENT or 1.15
local MAX_LEVEL      = GameConfig.PROGRESSION.MAX_LEVEL or 100

--- Calculate total XP required to reach a specific Level.
function LevelManager.getXPForLevel(level: number): number
    if level <= 1 then return 0 end
    return math.floor(BASE_XP * ((level - 1) ^ CURVE_EXPONENT))
end

--- Grant XP to a player and check for level ups.
function LevelManager.grantXP(player: Player, amount: number, source: string?): (boolean, number)
    if amount <= 0 then return false, 0 end

    local pm = _G.ProfileManager
    if not pm then return false, 0 end

    local profile = pm.getProfile(player)
    if not profile then return false, 0 end

    if profile.Level >= MAX_LEVEL then
        return false, 0 -- At max level cap
    end

    profile.Experience = math.floor(profile.Experience + amount)
    local initialLevel = profile.Level
    local newLevel     = initialLevel

    -- Level-up loop
    while newLevel < MAX_LEVEL do
        local requiredXP = LevelManager.getXPForLevel(newLevel + 1)
        if profile.Experience >= requiredXP then
            newLevel = newLevel + 1
        else
            break
        end
    end

    local levelsGained = newLevel - initialLevel

    if levelsGained > 0 then
        profile.Level = newLevel
        print(("[LevelManager] %s LEVELED UP! Level %d -> %d (Source: %s)"):format(
            player.Name, initialLevel, newLevel, source or "Progression"))

        -- Fire LevelUp event to client
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        if remotes then
            local events = remotes:FindFirstChild("Events")
            if events then
                local re = events:FindFirstChild(Enums.RemoteEvent.LevelUp) :: RemoteEvent?
                if re then
                    re:FireClient(player, {
                        OldLevel = initialLevel,
                        NewLevel = newLevel,
                        TotalXP  = profile.Experience,
                    })
                end
            end
        end
    end

    pm.pushProfileToClient(player)
    return levelsGained > 0, levelsGained
end

-- Self-register into _G
_G["LevelManager"] = LevelManager

print("[LevelManager] Initialized.")
return LevelManager
