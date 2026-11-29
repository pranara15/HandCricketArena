--[[
    RewardManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4 + Phase 6: Post-match reward calculation & daily login reward manager.

    RESPONSIBILITIES:
      • Calculates match rewards (Coins & XP based on outcome, runs, wickets)
      • Applies Phase 6 Coin/XP boost multipliers (from MonetizationManager)
      • Grants rewards via Economy & Level managers
      • Fires MatchRewardData RemoteEvent to trigger animated UI
      • Manages Daily Login Rewards & streak recovery logic

    Location in Studio: ServerScriptService > Managers > RewardManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local RewardManager = {}

local CFG_REWARDS   = GameConfig.PROGRESSION.MATCH_REWARDS
local DAILY_SCHEDULE = GameConfig.PROGRESSION.DAILY_REWARDS

-- ─── Post-Match Reward Calculation ───────────────────────────────────────────

function RewardManager.processPlayerMatchReward(
    player: Player,
    isWinner: boolean,
    isDraw: boolean,
    runsScored: number,
    wicketsTaken: number,
    ballsPlayed: number,
    extraFlags: { [string]: any }?
)
    local pm  = _G.ProfileManager
    local eco = _G.EconomyManager
    local lvl = _G.LevelManager
    local sm  = _G.StatisticManager

    if not pm or not eco or not lvl or not sm then return end

    local profile = pm.getProfile(player)
    if not profile then return end

    local oldLevel = profile.Level
    local oldXP    = profile.Experience

    -- Detect Practice match or Quitter
    local isPractice = extraFlags and (extraFlags.IsPractice == true or extraFlags.QueueType == "Practice") or false
    local isQuitter  = extraFlags and (extraFlags.IsQuitter == true or (extraFlags.Forfeit == true and not isWinner)) or false

    -- Compute Coin reward
    local coinsEarned = CFG_REWARDS.PLAY_MATCH_COINS
    if isWinner then
        coinsEarned += CFG_REWARDS.WIN_MATCH_COINS
    end
    coinsEarned += (runsScored * CFG_REWARDS.RUN_SCORED_COINS)
    coinsEarned += (wicketsTaken * CFG_REWARDS.WICKET_TAKEN_COINS)

    -- Compute XP reward
    local xpEarned = CFG_REWARDS.PLAY_MATCH_XP
    if isWinner then
        xpEarned += CFG_REWARDS.WIN_MATCH_XP
    end
    xpEarned += (runsScored * CFG_REWARDS.RUN_SCORED_XP)
    xpEarned += (wicketsTaken * CFG_REWARDS.WICKET_TAKEN_XP)

    -- Zero out XP for Practice matches and for quitters
    if isPractice or isQuitter then
        xpEarned = 0
    end
    -- Zero out coins for players who quit/forfeited
    if isQuitter then
        coinsEarned = 0
    end

    -- ── Phase 6: Apply boost multipliers ─────────────────────────────────────
    -- Multipliers come from MonetizationManager (Coin Booster / XP Booster gamepasses).
    -- BOOSTERS_ENABLED must be true in GameConfig.MONETIZATION before multipliers apply.
    -- Default to 1.0 (no boost) if MonetizationManager is not yet initialised or boosters are disabled.
    local mm = _G.MonetizationManager
    if mm and GameConfig.MONETIZATION.BOOSTERS_ENABLED then
        coinsEarned = math.floor(coinsEarned * mm.getCoinMultiplier(player))
        xpEarned    = math.floor(xpEarned    * mm.getXPMultiplier(player))
    end

    -- Record gameplay stats
    sm.recordMatchStats(player, isWinner, isDraw, runsScored, wicketsTaken, ballsPlayed, extraFlags)

    -- Grant Economy & XP
    if coinsEarned > 0 then
        eco.grantCoins(player, coinsEarned, "Match Completion")
    end
    local levelsGained = 0
    if xpEarned > 0 then
        local _, gained = lvl.grantXP(player, xpEarned, "Match Completion")
        levelsGained = gained or 0
    end

    local newLevel = profile.Level
    local newXP    = profile.Experience

    -- Send animated reward breakdown to client
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes then
        local events = remotes:FindFirstChild("Events")
        if events then
            local re = events:FindFirstChild(Enums.RemoteEvent.MatchRewardData) :: RemoteEvent?
            if re then
                re:FireClient(player, {
                    IsWinner     = isWinner,
                    IsDraw       = isDraw,
                    CoinsEarned  = coinsEarned,
                    XPEarned     = xpEarned,
                    RunsScored   = runsScored,
                    WicketsTaken = wicketsTaken,
                    OldLevel     = oldLevel,
                    NewLevel     = newLevel,
                    OldXP        = oldXP,
                    NewXP        = newXP,
                    LeveledUp    = levelsGained > 0,
                })
            end
        end
    end
end

-- ─── Daily Login Rewards ──────────────────────────────────────────────────────

function RewardManager.checkDailyRewardStatus(player: Player): table
    local pm = _G.ProfileManager
    if not pm then return { Streak = 1, ClaimedToday = false } end
    local profile = pm.getProfile(player)
    if not profile then return { Streak = 1, ClaimedToday = false } end

    local daily = profile.DailyReward
    local now = os.time()
    local lastClaimDay = math.floor(daily.LastClaimTimestamp / 86400)
    local todayDay     = math.floor(now / 86400)

    if lastClaimDay == todayDay then
        daily.ClaimedToday = true
    elseif todayDay - lastClaimDay > 1 then
        -- Missed a day: reset streak to 1
        daily.CurrentStreak = 1
        daily.ClaimedToday  = false
    else
        -- Next consecutive day
        daily.ClaimedToday = false
    end

    return {
        Streak       = daily.CurrentStreak > 0 and daily.CurrentStreak or 1,
        ClaimedToday = daily.ClaimedToday,
        Schedule     = DAILY_SCHEDULE,
    }
end

function RewardManager.claimDailyReward(player: Player): boolean
    local pm  = _G.ProfileManager
    local eco = _G.EconomyManager
    local lvl = _G.LevelManager
    local inv = _G.InventoryManager
    if not pm or not eco or not lvl or not inv then return false end

    local profile = pm.getProfile(player)
    if not profile then return false end

    local status = RewardManager.checkDailyRewardStatus(player)
    if status.ClaimedToday then
        return false -- Already claimed today
    end

    local streak = status.Streak
    local dayReward = DAILY_SCHEDULE[((streak - 1) % #DAILY_SCHEDULE) + 1]
    if not dayReward then return false end

    profile.DailyReward.LastClaimTimestamp = os.time()
    profile.DailyReward.ClaimedToday = true
    profile.DailyReward.CurrentStreak = streak + 1

    -- Deliver reward
    if dayReward.Type == "Coins" then
        eco.grantCoins(player, dayReward.Amount, "Daily Login Reward Day " .. tostring(dayReward.Day))
    elseif dayReward.Type == "XP" then
        lvl.grantXP(player, dayReward.Amount, "Daily Login Reward Day " .. tostring(dayReward.Day))
    elseif dayReward.Type == "Cosmetic" and dayReward.Id then
        inv.grantItem(player, dayReward.Id)
    elseif dayReward.Type == "Title" and dayReward.Id then
        inv.grantItem(player, dayReward.Id)
    end

    print(("[RewardManager] %s claimed Daily Reward Day %d (%s)"):format(player.Name, dayReward.Day, dayReward.Name))
    pm.pushProfileToClient(player)
    RewardManager.sendDailyRewardToClient(player)
    return true
end

function RewardManager.sendDailyRewardToClient(player: Player)
    local status = RewardManager.checkDailyRewardStatus(player)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes then
        local events = remotes:FindFirstChild("Events")
        if events then
            local re = events:FindFirstChild(Enums.RemoteEvent.DailyRewardData) :: RemoteEvent?
            if re then
                re:FireClient(player, status)
                print(("[RewardManager] Sent DailyRewardData to %s (Streak: %d, Claimed: %s)"):format(
                    player.Name, status.Streak, tostring(status.ClaimedToday)))
            end
        end
    end
end

-- Wire ClaimDailyReward RemoteEvent
local function wireRemotes()
    local remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
    local events  = remotes:WaitForChild("Events", 10)
    local claimRE = events:WaitForChild(Enums.RemoteEvent.ClaimDailyReward) :: RemoteEvent

    claimRE.OnServerEvent:Connect(function(player: Player)
        RewardManager.claimDailyReward(player)
    end)
end

task.spawn(wireRemotes)

-- Auto-prompt daily reward banner when player logs in
local function onPlayerJoined(player: Player)
    task.spawn(function()
        local pm = _G.ProfileManager
        local attempts = 0
        while attempts < 25 do
            if pm and pm.getProfile(player) then
                break
            end
            task.wait(0.4)
            attempts = attempts + 1
            pm = _G.ProfileManager
        end
        task.wait(2.0) -- Allow client HUD to load and camera intro to begin
        if player.Parent then
            RewardManager.sendDailyRewardToClient(player)
        end
    end)
end

local Players = game:GetService("Players")
Players.PlayerAdded:Connect(onPlayerJoined)
for _, p in ipairs(Players:GetPlayers()) do
    task.spawn(onPlayerJoined, p)
end

-- Self-register into _G
_G["RewardManager"] = RewardManager

print("[RewardManager] Initialized with auto-login Daily Reward dispatcher.")
return RewardManager
