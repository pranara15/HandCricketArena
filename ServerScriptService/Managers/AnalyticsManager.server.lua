--[[
    AnalyticsManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 8: Lightweight server-side analytics & retention funnel.

    DESIGN PHILOSOPHY:
      • Zero personal data collected (no UserId storage in event logs).
      • Events are counted in aggregate using in-memory counters with
        DataStore flush every 5 minutes.
      • All tracking calls are fire-and-forget (task.spawn wrapped) so
        they never stall gameplay code.
      • No third-party service dependencies.

    TRACKED EVENTS:
      Join, ReturnSession, SessionEnd,
      FirstPractice, PracticeStarted, PracticeCompleted,
      FirstMatch, FirstMatchComplete, SecondMatch,
      MatchFound, MatchStarted, MatchCompleted,
      MatchQuit, MatchDisconnect,
      RankedMatch, Team2v2Match, Team3v3Match,
      DailyRewardClaimed, SpinUsed, ShopViewed,
      CosmeticPurchased, RobuxPurchaseCompleted,
      ClubCreated, ClubJoined, EventJoined,
      FirstCosmetic, QueueJoined, QueueCancelled,
      TutorialStarted, TutorialCompleted

    RETENTION FUNNEL:
      Join -> FirstPractice -> FirstMatch -> FirstMatchComplete
      -> SecondMatch -> FirstCosmetic -> ReturnSession

    HOW TO READ DATA (Studio Server Console):
      _G.AnalyticsManager.printSummary()

    Location in Studio: ServerScriptService > Managers > AnalyticsManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local DataStoreService  = game:GetService("DataStoreService")
local Players           = game:GetService("Players")

-- ─── Config ───────────────────────────────────────────────────────────────────
local SUMMARY_STORE_NAME   = "HCA_Analytics_v1"
local SUMMARY_KEY_PREFIX   = "DailySummary_"
local FLUSH_INTERVAL_SEC   = 300   -- 5 minutes

-- ─── In-Memory Event Counters ─────────────────────────────────────────────────
local _counters:  { [string]: number }   = {}
local _funnel:    { [number]: table }    = {}
local _sessionStart: { [number]: number }= {}
local _dirty       = false

-- ─── DataStore ────────────────────────────────────────────────────────────────
local _summaryStore: DataStore? = nil
local _storeAvail   = false

local function initStore()
    local ok, result = pcall(function()
        return DataStoreService:GetDataStore(SUMMARY_STORE_NAME)
    end)
    if ok and result then
        _summaryStore = result
        _storeAvail   = true
        print("[AnalyticsManager] Summary DataStore ready:", SUMMARY_STORE_NAME)
    else
        warn("[AnalyticsManager] DataStore unavailable — analytics in-memory only.")
    end
end

-- ─── Counter Helpers ──────────────────────────────────────────────────────────
local function increment(eventName: string, amount: number?)
    _counters[eventName] = (_counters[eventName] or 0) + (amount or 1)
    _dirty = true
end

-- ─── Funnel Helper ────────────────────────────────────────────────────────────
local function markFunnel(userId: number, step: string)
    if not _funnel[userId] then
        _funnel[userId] = { Steps = {} }
    end
    local f = _funnel[userId]
    if not f.Steps[step] then
        f.Steps[step] = true
        increment("Funnel_" .. step)
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────
local AnalyticsManager = {}

function AnalyticsManager.track(eventName: string, player: Player?, count: number?)
    task.spawn(function()
        increment(eventName, count)
        if player then
            local uid = player.UserId
            -- Funnel steps (each counted only once per player per session)
            local funnelSteps = {
                FirstPractice       = true,
                FirstMatch          = true,
                FirstMatchComplete  = true,
                SecondMatch         = true,
                FirstCosmetic       = true,
                ReturnSession       = true,
            }
            if funnelSteps[eventName] then
                markFunnel(uid, eventName)
            end
        end
    end)
end

function AnalyticsManager.getCounters(): table
    local snapshot = {}
    for k, v in pairs(_counters) do snapshot[k] = v end
    return snapshot
end

function AnalyticsManager.printSummary()
    print("[AnalyticsManager] ═══ SESSION ANALYTICS SUMMARY ═══")
    local ordered = {}
    for k, v in pairs(_counters) do
        table.insert(ordered, { k, v })
    end
    table.sort(ordered, function(a, b) return a[1] < b[1] end)
    for _, pair in ipairs(ordered) do
        print(("  %-45s : %d"):format(pair[1], pair[2]))
    end
    print("[AnalyticsManager] ══════════════════════════════════")
end

local function flushToDailyStore()
    if not _storeAvail or not _summaryStore or not _dirty then return end
    local dateKey = SUMMARY_KEY_PREFIX .. os.date("%Y-%m-%d")
    local ok, err = pcall(function()
        _summaryStore:UpdateAsync(dateKey, function(existing)
            local merged = (type(existing) == "table") and existing or {}
            for event, count in pairs(_counters) do
                merged[event] = (merged[event] or 0) + count
            end
            merged["_LastFlush"] = os.time()
            return merged
        end)
    end)
    if ok then
        _dirty = false
        print("[AnalyticsManager] Daily summary flushed:", dateKey)
    else
        warn("[AnalyticsManager] Flush failed:", err)
    end
end

-- ─── Player Lifecycle Hooks ───────────────────────────────────────────────────
Players.PlayerAdded:Connect(function(player: Player)
    local uid = player.UserId
    _sessionStart[uid] = os.clock()
    _funnel[uid]       = { Steps = {} }
    AnalyticsManager.track("Join", player)

    -- Detect returning player after profile loads
    task.delay(3, function()
        if not player.Parent then return end
        local pm = _G.ProfileManager
        if not pm then return end
        local profile = pm.getProfile(player)
        if profile and (profile.TotalMatches or 0) > 0 then
            AnalyticsManager.track("ReturnSession", player)
        end
    end)
end)

Players.PlayerRemoving:Connect(function(player: Player)
    local uid = player.UserId
    AnalyticsManager.track("SessionEnd", player)

    -- Session duration bucketing
    local start = _sessionStart[uid]
    if start then
        local dur = os.clock() - start
        if dur < 60        then increment("SessionDuration_Under1Min")
        elseif dur < 300   then increment("SessionDuration_1to5Min")
        elseif dur < 900   then increment("SessionDuration_5to15Min")
        elseif dur < 1800  then increment("SessionDuration_15to30Min")
        else                    increment("SessionDuration_Over30Min")
        end
    end

    _sessionStart[uid] = nil
    _funnel[uid]       = nil
end)

-- ─── Periodic Flush ───────────────────────────────────────────────────────────
task.spawn(function()
    while true do
        task.wait(FLUSH_INTERVAL_SEC)
        if _dirty then
            pcall(flushToDailyStore)
        end
    end
end)

game:BindToClose(function()
    pcall(flushToDailyStore)
    task.wait(1)
end)

-- ─── Initialise ───────────────────────────────────────────────────────────────
task.spawn(initStore)

_G["AnalyticsManager"] = AnalyticsManager
print("[AnalyticsManager] Phase 8 analytics active.")
return AnalyticsManager
