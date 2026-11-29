--[[
    MissionManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4: Daily & Weekly missions manager.

    RESPONSIBILITIES:
      • Manages daily & weekly mission assignments & auto-refresh
      • Tracks progress for matches played, runs, wickets, wins
      • Server-side claim validation & reward distribution
      • Integrates with Economy & Level managers

    Location in Studio: ServerScriptService > Managers > MissionManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local TableUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("TableUtil"))

local MissionManager = {}

local MISSION_TEMPLATES = GameConfig.PROGRESSION.MISSIONS

local function getTodayDayId(): number
    return math.floor(os.time() / 86400) -- Day index since epoch
end

local function getThisWeekId(): number
    return math.floor(os.time() / (86400 * 7)) -- Week index since epoch
end

function MissionManager.checkAndRefreshMissions(player: Player)
    local pm = _G.ProfileManager
    if not pm then return end
    local profile = pm.getProfile(player)
    if not profile then return end

    local currentDay = getTodayDayId()
    local currentWeek = getThisWeekId()
    local updated = false

    -- Daily Refresh
    if profile.LastMissionResetDay ~= currentDay then
        profile.LastMissionResetDay = currentDay
        profile.DailyMissions = {}
        for _, tpl in ipairs(MISSION_TEMPLATES.Daily) do
            profile.DailyMissions[tpl.Id] = {
                Id        = tpl.Id,
                Progress  = 0,
                Completed = false,
                Claimed   = false,
            }
        end
        updated = true
    end

    -- Weekly Refresh
    if profile.LastMissionResetWeek ~= currentWeek then
        profile.LastMissionResetWeek = currentWeek
        profile.WeeklyMissions = {}
        for _, tpl in ipairs(MISSION_TEMPLATES.Weekly) do
            profile.WeeklyMissions[tpl.Id] = {
                Id        = tpl.Id,
                Progress  = 0,
                Completed = false,
                Claimed   = false,
            }
        end
        updated = true
    end

    if updated then
        pm.pushProfileToClient(player)
    end
end

function MissionManager.getMissionsData(player: Player): table
    MissionManager.checkAndRefreshMissions(player)

    local pm = _G.ProfileManager
    if not pm then return { Daily = {}, Weekly = {} } end
    local profile = pm.getProfile(player)
    if not profile then return { Daily = {}, Weekly = {} } end

    local dailyList = {}
    for _, tpl in ipairs(MISSION_TEMPLATES.Daily) do
        local mState = profile.DailyMissions[tpl.Id] or { Progress = 0, Completed = false, Claimed = false }
        table.insert(dailyList, {
            Id          = tpl.Id,
            Title       = tpl.Title,
            Description = tpl.Description,
            Target      = tpl.Target,
            Metric      = tpl.Metric,
            RewardCoins = tpl.RewardCoins,
            RewardXP    = tpl.RewardXP,
            Progress    = mState.Progress,
            Completed   = mState.Completed,
            Claimed     = mState.Claimed,
        })
    end

    local weeklyList = {}
    for _, tpl in ipairs(MISSION_TEMPLATES.Weekly) do
        local mState = profile.WeeklyMissions[tpl.Id] or { Progress = 0, Completed = false, Claimed = false }
        table.insert(weeklyList, {
            Id          = tpl.Id,
            Title       = tpl.Title,
            Description = tpl.Description,
            Target      = tpl.Target,
            Metric      = tpl.Metric,
            RewardCoins = tpl.RewardCoins,
            RewardXP    = tpl.RewardXP,
            Progress    = mState.Progress,
            Completed   = mState.Completed,
            Claimed     = mState.Claimed,
        })
    end

    return { Daily = dailyList, Weekly = weeklyList }
end

function MissionManager.updateMetric(player: Player, metric: string, amount: number)
    MissionManager.checkAndRefreshMissions(player)

    local pm = _G.ProfileManager
    if not pm then return end
    local profile = pm.getProfile(player)
    if not profile then return end

    local function processList(missionsDict, templates)
        for _, tpl in ipairs(templates) do
            if tpl.Metric == metric then
                local mState = missionsDict[tpl.Id]
                if mState and not mState.Completed then
                    mState.Progress = math.min(tpl.Target, mState.Progress + amount)
                    if mState.Progress >= tpl.Target then
                        mState.Completed = true
                        print(("[MissionManager] Mission Completed: '%s' for %s"):format(tpl.Title, player.Name))

                        -- Fire notification
                        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                        if remotes then
                            local events = remotes:FindFirstChild("Events")
                            if events then
                                local re = events:FindFirstChild(Enums.RemoteEvent.MissionUpdated) :: RemoteEvent?
                                if re then
                                    re:FireClient(player, {
                                        Id        = tpl.Id,
                                        Title     = tpl.Title,
                                        Completed = true,
                                        Claimed   = false,
                                    })
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    processList(profile.DailyMissions, MISSION_TEMPLATES.Daily)
    processList(profile.WeeklyMissions, MISSION_TEMPLATES.Weekly)

    pm.pushProfileToClient(player)
end

function MissionManager.claimMission(player: Player, missionId: string): boolean
    MissionManager.checkAndRefreshMissions(player)

    local pm = _G.ProfileManager
    if not pm then return false end
    local profile = pm.getProfile(player)
    if not profile then return false end

    local mState = profile.DailyMissions[missionId] or profile.WeeklyMissions[missionId]
    if not mState or not mState.Completed or mState.Claimed then
        return false -- Not eligible
    end

    -- Find template
    local tpl = nil
    for _, t in ipairs(MISSION_TEMPLATES.Daily) do if t.Id == missionId then tpl = t break end end
    if not tpl then
        for _, t in ipairs(MISSION_TEMPLATES.Weekly) do if t.Id == missionId then tpl = t break end end
    end

    if not tpl then return false end

    mState.Claimed = true

    -- Grant rewards
    local eco = _G.EconomyManager
    if eco and tpl.RewardCoins > 0 then
        eco.grantCoins(player, tpl.RewardCoins, "Mission: " .. tpl.Title)
    end

    local lvl = _G.LevelManager
    if lvl and tpl.RewardXP > 0 then
        lvl.grantXP(player, tpl.RewardXP, "Mission: " .. tpl.Title)
    end

    print(("[MissionManager] %s claimed reward for Mission '%s'"):format(player.Name, tpl.Title))
    pm.pushProfileToClient(player)
    return true
end

-- Wire ClaimMission RemoteEvent
local function wireRemotes()
    local remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
    local events  = remotes:WaitForChild("Events", 10)
    local claimRE = events:WaitForChild(Enums.RemoteEvent.ClaimMission) :: RemoteEvent

    claimRE.OnServerEvent:Connect(function(player: Player, payload: table)
        if typeof(payload) == "table" and payload.MissionId then
            MissionManager.claimMission(player, payload.MissionId)
        end
    end)
end

task.spawn(wireRemotes)

-- Self-register into _G
_G["MissionManager"] = MissionManager

print("[MissionManager] Initialized.")
return MissionManager
