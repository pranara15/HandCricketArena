--[[
    NetworkManager.client.lua
    ══════════════════════════════════════════════════════════════════
    Centralized Client Networking and Remotes Bridge for Phase 2.

    WHY THIS MODULE EXISTS:
      Caches all RemoteEvent and RemoteFunction references on startup to
      prevent individual UI controllers from racing on WaitForChild or
      duplicating boilerplate networking code. Provides client-side rate
      limiting and bridges incoming server remotes directly to SignalBus.

    HOW IT CONNECTS:
      Server Remotes  ──> NetworkManager (this file) ──> SignalBus ──> UI Controllers

    Location in Studio: StarterPlayer > StarterPlayerScripts > Systems > NetworkManager
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LocalPlayer = Players.LocalPlayer

local NetworkManager = {}
local _initialized = false

-- Local state tracking & rate limiting
local _lastEventTimes: { [string]: number } = {}
local RATE_LIMIT_SECONDS = 0.3

-- Remote Caches
local _events: { [string]: RemoteEvent } = {}
local _functions: { [string]: RemoteFunction } = {}

-- ─── Helper Functions ─────────────────────────────────────────────────────────

local function getRemotesFolder()
    return ReplicatedStorage:WaitForChild("Remotes", 20)
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function NetworkManager.init()
    if _initialized then return end
    _initialized = true

    local remotes = getRemotesFolder()
    local eventsFolder    = remotes:WaitForChild("Events", 10)
    local functionsFolder = remotes:WaitForChild("Functions", 10)

    -- Cache RemoteEvents (instant lookup with dynamic on-demand fallback)
    for _, name in pairs(Enums.RemoteEvent) do
        local re = eventsFolder:FindFirstChild(name)
        if re then
            _events[name] = re
        end
    end

    -- Cache RemoteFunctions (instant lookup with dynamic on-demand fallback)
    for _, name in pairs(Enums.RemoteFunction) do
        local rf = functionsFolder:FindFirstChild(name)
        if rf then
            _functions[name] = rf
        end
    end

    -- ─── Server -> Client Event Bridges ───────────────────────────────────────

    -- PlayerStateSync -> SignalBus "PlayerStateChanged"
    local stateSyncRE = _events[Enums.RemoteEvent.PlayerStateSync]
    if stateSyncRE then
        stateSyncRE.OnClientEvent:Connect(function(newState: string)
            SignalBus:Fire(Enums.Signal.PlayerStateChanged, newState)
        end)
    end

    -- QueueStatusUpdate -> SignalBus "QueueTimerTick"
    local statusRE = _events[Enums.RemoteEvent.QueueStatusUpdate]
    if statusRE then
        statusRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire(Enums.Signal.QueueTimerTick, data)
        end)
    end

    -- MatchFound -> SignalBus "MatchFound"
    local matchFoundRE = _events[Enums.RemoteEvent.MatchFound]
    if matchFoundRE then
        matchFoundRE.OnClientEvent:Connect(function(matchData: table)
            SignalBus:Fire(Enums.Signal.MatchFound, matchData)
        end)
    end

    -- MatchDeclined -> SignalBus "MatchDeclined"
    local matchDeclRE = _events[Enums.RemoteEvent.MatchDeclined]
    if matchDeclRE then
        matchDeclRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire(Enums.Signal.MatchDeclined, data)
        end)
    end

    -- TeleportStart -> SignalBus "TeleportInitiated" & "LoadingScreenToggle"
    local teleportStartRE = _events[Enums.RemoteEvent.TeleportStart]
    if teleportStartRE then
        teleportStartRE.OnClientEvent:Connect(function(teleportData: table)
            SignalBus:Fire(Enums.Signal.TeleportInitiated, teleportData)
            SignalBus:Fire(Enums.Signal.LoadingScreenToggle, true, teleportData)
        end)
    end

    -- MatchFeedUpdate -> SignalBus "MatchFeedUpdated"
    local matchFeedRE = _events[Enums.RemoteEvent.MatchFeedUpdate]
    if matchFeedRE then
        matchFeedRE.OnClientEvent:Connect(function(feedData: table)
            SignalBus:Fire(Enums.Signal.MatchFeedUpdated, feedData)
        end)
    end

    -- MatchEnd -> SignalBus "MatchEnd"
    local matchEndRE = _events[Enums.RemoteEvent.MatchEnd]
    if matchEndRE then
        matchEndRE.OnClientEvent:Connect(function(resultsData: table)
            SignalBus:Fire("MatchEnd", resultsData)
        end)
    end

    -- ─── Phase 3: Gameplay Remote Bridges ────────────────────────────────────────

    -- MatchIntroStart → SignalBus "MatchIntroReceived"
    local matchIntroRE = _events[Enums.RemoteEvent.MatchIntroStart]
    if matchIntroRE then
        matchIntroRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire(Enums.Signal.MatchIntroReceived, data)
        end)
    end

    -- TossResult → SignalBus "TossResultReceived"
    local tossResultRE = _events[Enums.RemoteEvent.TossResult]
    if tossResultRE then
        tossResultRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire(Enums.Signal.TossResultReceived, data)
        end)
    end

    -- MatchStateSync → SignalBus "MatchStateSynced"
    local matchSyncRE = _events[Enums.RemoteEvent.MatchStateSync]
    if matchSyncRE then
        matchSyncRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire(Enums.Signal.MatchStateSynced, data)
        end)
    end

    -- BallResult → SignalBus "BallResolved"
    local ballResultRE = _events[Enums.RemoteEvent.BallResult]
    if ballResultRE then
        ballResultRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire(Enums.Signal.BallResolved, data)
        end)
    end

    -- InningsBreak → SignalBus "InningsChanged"
    local inningsBreakRE = _events[Enums.RemoteEvent.InningsBreak]
    if inningsBreakRE then
        inningsBreakRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire(Enums.Signal.InningsChanged, data)
        end)
    end

    -- MatchResult → SignalBus "MatchEnded"
    local matchResultRE = _events[Enums.RemoteEvent.MatchResult]
    if matchResultRE then
        matchResultRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire(Enums.Signal.MatchEnded, data)
        end)
    end

    -- PlayerAnimUpdate → SignalBus "AnimationRequest"
    local animUpdateRE = _events[Enums.RemoteEvent.PlayerAnimUpdate]
    if animUpdateRE then
        animUpdateRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire(Enums.Signal.AnimationRequest, data)
        end)
    end

    -- CountdownTick → SignalBus "CountdownTick"
    local countdownRE = _events[Enums.RemoteEvent.CountdownTick]
    if countdownRE then
        countdownRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire(Enums.Signal.CountdownTick, data)
        end)
    end

    -- ─── Phase 4: Progression Remote Bridges ──────────────────────────────────

    -- ProfileUpdated → SignalBus "ProfileDataUpdated"
    local profileUpdatedRE = _events[Enums.RemoteEvent.ProfileUpdated]
    if profileUpdatedRE then
        profileUpdatedRE.OnClientEvent:Connect(function(profileData: table)
            SignalBus:Fire(Enums.Signal.ProfileDataUpdated, profileData)
        end)
    end

    -- MatchRewardData → SignalBus "MatchRewardsReceived"
    local matchRewardRE = _events[Enums.RemoteEvent.MatchRewardData]
    if matchRewardRE then
        matchRewardRE.OnClientEvent:Connect(function(rewardData: table)
            SignalBus:Fire(Enums.Signal.MatchRewardsReceived, rewardData)
        end)
    end

    -- DailyRewardData → SignalBus "OpenDailyRewardUI"
    local dailyRewardRE = _events[Enums.RemoteEvent.DailyRewardData]
    if dailyRewardRE then
        dailyRewardRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire(Enums.Signal.OpenDailyRewardUI, data)
        end)
    end

    -- AchievementUnlocked → SignalBus "PushNotification"
    local achUnlockedRE = _events[Enums.RemoteEvent.AchievementUnlocked]
    if achUnlockedRE then
        achUnlockedRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire("PushNotification", {
                Title = "Achievement Unlocked! 🏆",
                Body  = (data.Title or "Achievement") .. " - +" .. (data.RewardCoins or 0) .. " Coins",
                Icon  = "🏆",
                Duration = 5,
                Color = Color3.fromRGB(255, 215, 0),
            })
        end)
    end

    -- MissionUpdated → SignalBus "PushNotification" if completed
    local missionUpdateRE = _events[Enums.RemoteEvent.MissionUpdated]
    if missionUpdateRE then
        missionUpdateRE.OnClientEvent:Connect(function(data: table)
            if data.Completed and not data.Claimed then
                SignalBus:Fire("PushNotification", {
                    Title = "Mission Complete! 🎯",
                    Body  = (data.Title or "Mission") .. " is ready to claim!",
                    Icon  = "🎯",
                    Duration = 4,
                    Color = Color3.fromRGB(60, 200, 90),
                })
            end
        end)
    end

    -- LevelUp → SignalBus "PushNotification"
    local levelUpRE = _events[Enums.RemoteEvent.LevelUp]
    if levelUpRE then
        levelUpRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire("PushNotification", {
                Title = "LEVEL UP! ⭐ Level " .. tostring(data.NewLevel or 1),
                Body  = "Congratulations! Keep playing to unlock more rewards.",
                Icon  = "⭐",
                Duration = 6,
                Color = Color3.fromRGB(170, 60, 255),
            })
        end)
    end

    -- NotifyProgression → SignalBus "PushNotification"
    local notifyProgRE = _events[Enums.RemoteEvent.NotifyProgression]
    if notifyProgRE then
        notifyProgRE.OnClientEvent:Connect(function(data: table)
            SignalBus:Fire("PushNotification", data)
        end)
    end

    -- ProfileUpdated → SignalBus "ProfileUpdated" & "InventoryUpdated"
    local profileUpdatedRE = _events[Enums.RemoteEvent.ProfileUpdated]
    if profileUpdatedRE then
        profileUpdatedRE.OnClientEvent:Connect(function(profileData: table)
            SignalBus:Fire("ProfileUpdated", profileData)
            SignalBus:Fire("InventoryUpdated")
            pcall(function()
                if Enums.Signal and Enums.Signal.ProfileDataLoaded then
                    SignalBus:Fire(Enums.Signal.ProfileDataLoaded, profileData)
                end
            end)
        end)
    end

    print("[NetworkManager] All matchmaking, infrastructure, gameplay & progression remotes cached and bridged to SignalBus.")
end

--- Get cached RemoteEvent safely (with dynamic on-demand fetch)
---@param name string
---@return RemoteEvent?
function NetworkManager.getEvent(name: string): RemoteEvent?
    if _events[name] then return _events[name] end
    local remotes = getRemotesFolder()
    local eventsFolder = remotes and remotes:FindFirstChild("Events")
    if eventsFolder then
        local re = eventsFolder:FindFirstChild(name) or eventsFolder:WaitForChild(name, 2) :: RemoteEvent?
        if re then
            _events[name] = re
            return re
        end
    end
    return nil
end

--- Get cached RemoteFunction safely (with dynamic on-demand fetch)
---@param name string
---@return RemoteFunction?
function NetworkManager.getFunction(name: string): RemoteFunction?
    if _functions[name] then return _functions[name] end
    local remotes = getRemotesFolder()
    local functionsFolder = remotes and remotes:FindFirstChild("Functions")
    if functionsFolder then
        local rf = functionsFolder:FindFirstChild(name) or functionsFolder:WaitForChild(name, 2) :: RemoteFunction?
        if rf then
            _functions[name] = rf
            return rf
        end
    end
    return nil
end

--- Fire a RemoteEvent to server with rate limiting guard
---@param eventName string
---@param ... any
function NetworkManager.fireServer(eventName: string, ...: any)
    local re = NetworkManager.getEvent(eventName)
    if not re then
        return
    end

    local now = os.clock()
    local last = _lastEventTimes[eventName] or 0
    if now - last < RATE_LIMIT_SECONDS then
        -- Rate limited locally
        return
    end
    _lastEventTimes[eventName] = now

    re:FireServer(...)
end

--- Invoke a RemoteFunction on server with pcall guard
---@param funcName string
---@param ... any
---@return boolean success, any result
function NetworkManager.invokeServer(funcName: string, ...: any): (boolean, any)
    local rf = NetworkManager.getFunction(funcName)
    if not rf then
        return false, "Unregistered RemoteFunction: " .. tostring(funcName)
    end

    return pcall(function(...)
        return rf:InvokeServer(...)
    end, ...)
end

return NetworkManager
