--[[
    AchievementManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4: Player achievement tracking, evaluation & rewards.

    RESPONSIBILITIES:
      • Evaluates player stats against achievement criteria
      • Awards coins & XP on unlock
      • Fires AchievementUnlocked RemoteEvent to client
      • Auto-persists progress into player profile

    Location in Studio: ServerScriptService > Managers > AchievementManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local AchievementManager = {}

local ACHIEVEMENTS_DEF = GameConfig.PROGRESSION.ACHIEVEMENTS

local function getAchievementDef(id: string): table?
    for _, ach in ipairs(ACHIEVEMENTS_DEF) do
        if ach.Id == id then return ach end
    end
    return nil
end

function AchievementManager.getAchievementsData(player: Player): table
    local pm = _G.ProfileManager
    if not pm then return {} end
    local profile = pm.getProfile(player)
    if not profile then return {} end

    local userAchs = profile.Achievements or {}
    local result = {}

    for _, def in ipairs(ACHIEVEMENTS_DEF) do
        local userState = userAchs[def.Id] or { Unlocked = false, UnlockedAt = 0, Progress = 0 }
        table.insert(result, {
            Id          = def.Id,
            Title       = def.Title,
            Description = def.Description,
            RewardCoins = def.RewardCoins,
            RewardXP    = def.RewardXP,
            Category    = def.Category,
            Unlocked    = userState.Unlocked,
            UnlockedAt  = userState.UnlockedAt,
            Progress    = userState.Progress,
        })
    end

    return result
end

function AchievementManager.evaluateProgress(player: Player, achId: string, currentVal: number): boolean
    local pm = _G.ProfileManager
    if not pm then return false end

    local profile = pm.getProfile(player)
    if not profile then return false end

    local def = getAchievementDef(achId)
    if not def then return false end

    profile.Achievements[achId] = profile.Achievements[achId] or { Unlocked = false, UnlockedAt = 0, Progress = 0 }
    local achState = profile.Achievements[achId]

    if achState.Unlocked then return false end -- Already unlocked

    achState.Progress = currentVal

    -- Evaluation criteria
    local unlocked = false
    if achId == "first_match" and currentVal >= 1 then unlocked = true
    elseif achId == "first_win" and currentVal >= 1 then unlocked = true
    elseif achId == "runs_100" and currentVal >= 100 then unlocked = true
    elseif achId == "runs_500" and currentVal >= 500 then unlocked = true
    elseif achId == "runs_1000" and currentVal >= 1000 then unlocked = true
    elseif achId == "matches_50" and currentVal >= 50 then unlocked = true
    elseif achId == "matches_100" and currentVal >= 100 then unlocked = true
    elseif achId == "win_streak_10" and currentVal >= 10 then unlocked = true
    elseif achId == "highest_score" and currentVal >= 30 then unlocked = true
    elseif achId == "perfect_chase" and currentVal >= 1 then unlocked = true
    elseif achId == "clutch_victory" and currentVal >= 1 then unlocked = true
    end

    if unlocked then
        achState.Unlocked = true
        achState.UnlockedAt = os.time()

        print(("[AchievementManager] UNLOCKED '%s' for %s!"):format(def.Title, player.Name))

        -- Grant rewards
        local eco = _G.EconomyManager
        if eco and def.RewardCoins > 0 then
            eco.grantCoins(player, def.RewardCoins, "Achievement: " .. def.Title)
        end

        local lvl = _G.LevelManager
        if lvl and def.RewardXP > 0 then
            lvl.grantXP(player, def.RewardXP, "Achievement: " .. def.Title)
        end

        -- Notify Client
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        if remotes then
            local events = remotes:FindFirstChild("Events")
            if events then
                local re = events:FindFirstChild(Enums.RemoteEvent.AchievementUnlocked) :: RemoteEvent?
                if re then
                    re:FireClient(player, {
                        Id          = def.Id,
                        Title       = def.Title,
                        RewardCoins = def.RewardCoins,
                        RewardXP    = def.RewardXP,
                    })
                end
            end
        end

        pm.pushProfileToClient(player)
        return true
    end

    return false
end

-- Self-register into _G
_G["AchievementManager"] = AchievementManager

print("[AchievementManager] Initialized.")
return AchievementManager
