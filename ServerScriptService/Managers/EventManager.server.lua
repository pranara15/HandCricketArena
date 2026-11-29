--[[
    EventManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 7: Server-Authoritative Event System for Hand Cricket Arena.

    WHY THIS MODULE EXISTS:
      Manages configurable game events (win streaks, run challenges,
      team play events, etc.) with server-side progress tracking,
      milestone rewards, and temporary event leaderboards.

    WHAT EVENTS DO:
      • Track player progress toward objectives (Wins, Runs, Wickets,
        TeamPlay, PlayMatch, WinStreak, Club XP)
      • Award rewards at configurable milestones
      • Maintain a live event leaderboard
      • Archive at end; rewards paid exactly once

    WHAT EVENTS DO NOT DO:
      • Events never modify Hand Cricket gameplay mechanics
      • Events never grant competitive advantages
      • Events never allow client-side progress claims

    SECURITY:
      • Progress is incremented ONLY from server-internal calls
        (CricketGameplayService fires ClubManager/EventManager after match end)
      • Clients can only READ progress via RemoteFunction
      • Reward claims are validated server-side with idempotency guard

    HOW IT CONNECTS:
      CricketGameplayService ──(onMatchEnd)──> EventManager.onMatchResult(...)
      EventManager ──> RewardManager (coins/XP)
      EventManager ──> InventoryManager (cosmetics/titles)
      EventManager ──> ClubManager.awardEventBonus(...)
      EventManager ──> GlobalLeaderboardManager.updateEventScore(...)

    Location in Studio: ServerScriptService > Managers > EventManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local DataStoreService  = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local EVT_CFG = GameConfig.EVENTS or {}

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

local eventDataRE = getEvent(Enums.RemoteEvent.EventData or "EventData")
local notifyRE    = getEvent(Enums.RemoteEvent.NotificationPush or "NotificationPush")

-- ─── DataStore ────────────────────────────────────────────────────────────────
local _evtStore: DataStore? = nil
local _storeOk, _storeDs = pcall(function()
    return DataStoreService:GetDataStore(EVT_CFG.DATASTORE_NAME or "HCA_EventProgress_v1")
end)
if _storeOk and _storeDs then
    _evtStore = _storeDs
    print("[EventManager] Event DataStore ready.")
else
    warn("[EventManager] Event DataStore unavailable — running in-memory only.")
end

-- ─── State ────────────────────────────────────────────────────────────────────
-- _activeEvents[eventId] = EventDefinition + runtime state
local _activeEvents: { [string]: table } = {}
-- _progress[userId][eventId] = { Progress, ClaimedMilestones = { [n] = true } }
local _progress: { [number]: { [string]: table } } = {}
-- _eventLeaderboard[eventId] = { [userId] = score }
local _eventLeaderboard: { [string]: { [number]: number } } = {}
-- Dirty set for save cycle
local _dirty: { [number]: { [string]: boolean } } = {}

-- ─── Helpers ──────────────────────────────────────────────────────────────────

local function getKey(userId: number, eventId: string): string
    return (EVT_CFG.DATASTORE_KEY_PREFIX or "EP_") .. tostring(userId) .. "_" .. eventId
end

local function saveProgress(userId: number, eventId: string)
    if not _evtStore then return end
    local prog = _progress[userId] and _progress[userId][eventId]
    if not prog then return end
    pcall(function()
        _evtStore:SetAsync(getKey(userId, eventId), prog)
    end)
    if _dirty[userId] then _dirty[userId][eventId] = nil end
end

local function loadProgress(userId: number, eventId: string): table
    local default = { Progress = 0, ClaimedMilestones = {} }
    if not _evtStore then return default end
    local ok, data = pcall(function()
        return _evtStore:GetAsync(getKey(userId, eventId))
    end)
    if ok and type(data) == "table" then return data end
    return default
end

local function markDirty(userId: number, eventId: string)
    if not _dirty[userId] then _dirty[userId] = {} end
    _dirty[userId][eventId] = true
end

local function getProgress(userId: number, eventId: string): table
    if not _progress[userId] then _progress[userId] = {} end
    if not _progress[userId][eventId] then
        _progress[userId][eventId] = loadProgress(userId, eventId)
    end
    return _progress[userId][eventId]
end

-- Check and advance event status based on timestamps
local function refreshEventStatuses()
    local now = os.time()
    for eventId, evt in pairs(_activeEvents) do
        if evt.Status == Enums.EventStatus.Upcoming then
            if evt.StartTime > 0 and now >= evt.StartTime then
                evt.Status = Enums.EventStatus.Active
                SignalBus:Fire(Enums.Signal.EventStarted, evt)
                -- Notify all players
                for _, p in ipairs(Players:GetPlayers()) do
                    notifyRE:FireClient(p, {
                        Title = ("🎯 Event Started: %s"):format(evt.Name),
                        Body  = evt.Description or "",
                        Icon  = evt.Icon or "🎯",
                        Color = Color3.fromRGB(80, 200, 130),
                    })
                end
            end
        elseif evt.Status == Enums.EventStatus.Active then
            if evt.EndTime > 0 and now >= evt.EndTime then
                evt.Status = Enums.EventStatus.Ended
                -- Freeze leaderboard
                evt.FrozenLeaderboard = _eventLeaderboard[eventId] and
                    (function()
                        local flat = {}
                        for uid, score in pairs(_eventLeaderboard[eventId]) do
                            local p = Players:GetPlayerByUserId(uid)
                            table.insert(flat, { UserId = uid, Name = p and p.DisplayName or tostring(uid), Score = score })
                        end
                        table.sort(flat, function(a, b) return a.Score > b.Score end)
                        return flat
                    end)() or {}
                SignalBus:Fire(Enums.Signal.EventEnded, evt)
                -- Notify all players
                for _, p in ipairs(Players:GetPlayers()) do
                    notifyRE:FireClient(p, {
                        Title = ("🏁 Event Ended: %s"):format(evt.Name),
                        Body  = "Thanks for participating! Check your rewards.",
                        Icon  = "🏁",
                    })
                end
                print(("[EventManager] Event '%s' ended."):format(evt.Name))
            end
        end
    end
end

-- Push event data snapshot to a specific player
local function pushEventDataToPlayer(player: Player)
    if not player.Parent then return end
    local userId = player.UserId
    local eventList = {}

    for eventId, evt in pairs(_activeEvents) do
        if evt.Status == Enums.EventStatus.Active or evt.Status == Enums.EventStatus.Ended then
            local prog = getProgress(userId, eventId)

            -- Build leaderboard top 10
            local lbEntries = {}
            if _eventLeaderboard[eventId] then
                local flat = {}
                for uid, score in pairs(_eventLeaderboard[eventId]) do
                    local p = Players:GetPlayerByUserId(uid)
                    table.insert(flat, { UserId = uid, Name = p and p.DisplayName or tostring(uid), Score = score })
                end
                table.sort(flat, function(a, b) return a.Score > b.Score end)
                for i = 1, math.min(10, #flat) do
                    lbEntries[i] = flat[i]
                end
            end

            table.insert(eventList, {
                EventId    = eventId,
                Name       = evt.Name,
                Description= evt.Description,
                Icon       = evt.Icon,
                Type       = evt.Type,
                Target     = evt.Target,
                Progress   = prog.Progress,
                Status     = evt.Status,
                Rewards    = evt.Rewards,
                ClaimedMilestones = prog.ClaimedMilestones,
                EndTime    = evt.EndTime,
                StartTime  = evt.StartTime,
                Leaderboard= lbEntries,
            })
        end
    end

    eventDataRE:FireClient(player, { Events = eventList })
end

-- ─── Milestone Reward Dispatch ────────────────────────────────────────────────

local function dispatchMilestoneReward(player: Player, reward: table, eventName: string)
    local eco = _G.EconomyManager
    local lvl = _G.LevelManager
    local inv = _G.InventoryManager

    if reward.Type == "Coins" and eco then
        eco.grantCoins(player, reward.Amount or 0, "Event: " .. eventName)
    elseif reward.Type == "XP" and lvl then
        lvl.grantXP(player, reward.Amount or 0, "Event: " .. eventName)
    elseif (reward.Type == "Title" or reward.Type == "Cosmetic") and inv and reward.Id then
        inv.grantItem(player, reward.Id)
    end

    -- Club XP bonus
    local cm = _G.ClubManager
    if cm then
        task.spawn(function()
            cm.awardEventBonus(player.UserId, GameConfig.CLUBS.XP_EVENT_BONUS or 20)
        end)
    end

    notifyRE:FireClient(player, {
        Title = "🎁 Event Reward!",
        Body  = ("Milestone reached in '%s'! Reward: %s"):format(eventName,
            reward.Type == "Coins" and (tostring(reward.Amount) .. " 🪙") or
            reward.Type == "XP"    and (tostring(reward.Amount) .. " XP") or
            (reward.Id or "Item")),
        Icon  = "🎁",
        Color = Color3.fromRGB(255, 200, 50),
    })

    local pm = _G.ProfileManager
    if pm then pm.pushProfileToClient(player) end
end

-- ─── Public API ───────────────────────────────────────────────────────────────
local EventManager = {}

--- Initialize events from GameConfig on server start.
function EventManager.initialize()
    local now = os.time()
    for _, def in ipairs(EVT_CFG.DEFINITIONS or {}) do
        local startTime = (def.StartTime and def.StartTime > 0) and def.StartTime or now
        local endTime   = startTime + (def.Duration or 604800)

        local status = Enums.EventStatus.Upcoming
        if now >= startTime and now < endTime then
            status = Enums.EventStatus.Active
        elseif now >= endTime then
            status = Enums.EventStatus.Ended
        end

        _activeEvents[def.EventId] = {
            EventId     = def.EventId,
            Name        = def.Name,
            Description = def.Description,
            Icon        = def.Icon or "🎯",
            Type        = def.Type,
            Target      = def.Target,
            Rewards     = def.Rewards or {},
            StartTime   = startTime,
            EndTime     = endTime,
            Status      = status,
            LeaderboardMetric = def.LeaderboardMetric,
            IsPublic    = def.IsPublic ~= false,
        }
        _eventLeaderboard[def.EventId] = {}

        if status == Enums.EventStatus.Active then
            print(("[EventManager] Event '%s' is ACTIVE."):format(def.Name))
        end
    end

    -- Status refresh loop
    task.spawn(function()
        while true do
            task.wait(60)
            refreshEventStatuses()
        end
    end)

    print(("[EventManager] Initialized %d event(s)."):format(#EVT_CFG.DEFINITIONS or 0))
end

--- Called by server match systems after each match completes.
--- This is the ONLY way event progress is updated — never from client.
---@param player Player
---@param matchResult table  { isWin, isDraw, runsScored, wicketsTaken, isTeamWin, isRankedWin, currentWinStreak }
function EventManager.onMatchResult(player: Player, matchResult: table)
    local userId = player.UserId
    local changed = false

    for eventId, evt in pairs(_activeEvents) do
        if evt.Status ~= Enums.EventStatus.Active then continue end
        local prog = getProgress(userId, eventId)

        local delta = 0

        if evt.Type == Enums.EventType.Win and matchResult.isWin then
            delta = 1
        elseif evt.Type == Enums.EventType.Runs then
            delta = matchResult.runsScored or 0
        elseif evt.Type == Enums.EventType.Wickets then
            delta = matchResult.wicketsTaken or 0
        elseif evt.Type == Enums.EventType.TeamPlay and matchResult.isTeamWin then
            delta = 1
        elseif evt.Type == Enums.EventType.PlayMatch then
            delta = 1
        elseif evt.Type == Enums.EventType.WinStreak then
            -- WinStreak: progress = current streak value (not cumulative)
            delta = 0
            local streak = matchResult.currentWinStreak or 0
            if streak > prog.Progress then
                prog.Progress = streak
                changed = true
            end
        end

        if delta > 0 and evt.Type ~= Enums.EventType.WinStreak then
            prog.Progress = prog.Progress + delta
            changed = true
        end

        -- Update event leaderboard score
        local lbScore = prog.Progress
        _eventLeaderboard[eventId][userId] = math.max(
            _eventLeaderboard[eventId][userId] or 0, lbScore)

        -- Check milestone rewards
        for _, reward in ipairs(evt.Rewards or {}) do
            local ms = reward.Milestone
            if ms and prog.Progress >= ms and not prog.ClaimedMilestones[ms] then
                prog.ClaimedMilestones[ms] = true
                task.spawn(function()
                    dispatchMilestoneReward(player, reward, evt.Name)
                end)
                SignalBus:Fire(Enums.Signal.EventRewardClaimed, player, eventId, ms)
            end
        end

        if changed then
            markDirty(userId, eventId)
            SignalBus:Fire(Enums.Signal.EventProgressUpdated, player, eventId, prog.Progress)
        end
    end

    if changed then
        task.spawn(function() pushEventDataToPlayer(player) end)
    end
end

--- Get event data + progress for a specific player (used by RemoteFunction handler).
---@param player Player
---@return table
function EventManager.getEventDataForPlayer(player: Player): table
    local userId = player.UserId
    local eventList = {}

    for eventId, evt in pairs(_activeEvents) do
        if evt.Status == Enums.EventStatus.Active or evt.Status == Enums.EventStatus.Ended then
            local prog = getProgress(userId, eventId)

            local lbEntries = {}
            if _eventLeaderboard[eventId] then
                local flat = {}
                for uid, score in pairs(_eventLeaderboard[eventId]) do
                    local p = Players:GetPlayerByUserId(uid)
                    table.insert(flat, { UserId = uid, Name = p and p.DisplayName or tostring(uid), Score = score })
                end
                table.sort(flat, function(a, b) return a.Score > b.Score end)
                for i = 1, math.min(10, #flat) do lbEntries[i] = flat[i] end
            end

            table.insert(eventList, {
                EventId    = eventId,
                Name       = evt.Name,
                Description= evt.Description,
                Icon       = evt.Icon,
                Type       = evt.Type,
                Target     = evt.Target,
                Progress   = prog.Progress,
                Status     = evt.Status,
                Rewards    = evt.Rewards,
                ClaimedMilestones = prog.ClaimedMilestones,
                EndTime    = evt.EndTime,
                StartTime  = evt.StartTime,
                Leaderboard= lbEntries,
            })
        end
    end

    return { Events = eventList }
end

--- Get list of active event IDs.
---@return { string }
function EventManager.getActiveEventIds(): { string }
    local ids = {}
    for id, evt in pairs(_activeEvents) do
        if evt.Status == Enums.EventStatus.Active then
            table.insert(ids, id)
        end
    end
    return ids
end

-- ─── Player Lifecycle ─────────────────────────────────────────────────────────

Players.PlayerAdded:Connect(function(player: Player)
    task.delay(5, function()
        if player.Parent then
            pushEventDataToPlayer(player)
        end
    end)
end)

Players.PlayerRemoving:Connect(function(player: Player)
    local userId = player.UserId
    -- Save all dirty event progress for this player
    if _dirty[userId] then
        for eventId in pairs(_dirty[userId]) do
            task.spawn(function() saveProgress(userId, eventId) end)
        end
    end
    _progress[userId] = nil
    _dirty[userId]    = nil
end)

-- ─── Periodic Save ────────────────────────────────────────────────────────────

task.spawn(function()
    while true do
        task.wait(EVT_CFG.SAVE_INTERVAL or 120)
        for userId, eventMap in pairs(_dirty) do
            for eventId in pairs(eventMap) do
                local player = Players:GetPlayerByUserId(userId)
                if player then
                    task.spawn(function() saveProgress(userId, eventId) end)
                end
            end
        end
    end
end)

game:BindToClose(function()
    print("[EventManager] Server shutting down — saving event progress...")
    for userId, eventMap in pairs(_dirty) do
        for eventId in pairs(eventMap) do
            saveProgress(userId, eventId)
        end
    end
    task.wait(1)
end)

-- ─── Self Register ───────────────────────────────────────────────────────────
_G.EventManager = EventManager

-- Initialize events on server start
EventManager.initialize()

print("[EventManager] Online. Event system ready.")
