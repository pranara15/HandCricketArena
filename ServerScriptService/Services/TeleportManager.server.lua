--[[
    TeleportManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Roblox Teleportation Orchestrator for Hand Cricket Arena.

    WHY THIS MODULE EXISTS:
      Coordinates client loading screen triggers, server transfer execution via
      TeleportService, and fallback handling if a transfer fails. Also manages
      the safe return-to-lobby flow after matches conclude.

    HOW IT CONNECTS:
      MatchmakingService / MatchManager
          ↓  calls initiateMatchTeleport() / returnToLobby()
      TeleportManager  (this file)
          ↓  fires TeleportStart RemoteEvent → Client LoadingScreenController
          ↓  uses PrivateServerManager & PlayerStateManager

    Location in Studio: ServerScriptService > Services > TeleportManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService   = game:GetService("TeleportService")
local RunService        = game:GetService("RunService")
local Players           = game:GetService("Players")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig  = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

-- ─── Remotes ──────────────────────────────────────────────────────────────────
local Remotes         = ReplicatedStorage:WaitForChild("Remotes", 20)
local Events          = Remotes:WaitForChild("Events", 10)
local teleportStartRE = Events:WaitForChild(Enums.RemoteEvent.TeleportStart, 10) :: RemoteEvent
local notifyRE        = Events:WaitForChild(Enums.RemoteEvent.NotificationPush, 10) :: RemoteEvent

-- Helper managers
local function getPSM()
    return _G.PlayerStateManager
end

local function getPSManager()
    return _G.PrivateServerManager
end

local function getMatchManager()
    return _G.MatchManager
end

-- ─── Public API ───────────────────────────────────────────────────────────────
local TeleportManager = {}

--- Initiate the match teleport flow after both players accept
---@param p1 Player
---@param p2 Player
---@param matchId string
---@param queueType string
function TeleportManager.initiateMatchTeleport(p1: Player, p2: Player, matchId: string, queueType: string)
    local psm = getPSM()
    local psmgr = getPSManager()

    if psm then
        if p1 and p1.Parent then psm.setState(p1, Enums.PlayerState.TeleportPending) end
        if p2 and p2.Parent then psm.setState(p2, Enums.PlayerState.TeleportPending) end
    end

    -- 1. Reserve match server
    local reservationOk, reservationData = false, nil
    if psmgr then
        reservationOk, reservationData = psmgr.reserveMatchServer(matchId, queueType, { p1, p2 })
    end

    if not reservationOk or not reservationData then
        warn("[TeleportManager] Server reservation failed for match:", matchId)
        TeleportManager.abortTeleport(p1, p2, "Server reservation failed")
        return
    end

    -- 2. Notify Clients -> Triggers LoadingScreenController on client
    local payload1 = {
        MatchId      = matchId,
        QueueType    = queueType,
        OpponentName = p2 and p2.DisplayName or "Opponent",
        OpponentId   = p2 and p2.UserId or 0,
        IsSimulated  = RunService:IsStudio() or GameConfig.TELEPORT.STUDIO_SIMULATION_MODE,
    }

    local payload2 = {
        MatchId      = matchId,
        QueueType    = queueType,
        OpponentName = p1 and p1.DisplayName or "Opponent",
        OpponentId   = p1 and p1.UserId or 0,
        IsSimulated  = RunService:IsStudio() or GameConfig.TELEPORT.STUDIO_SIMULATION_MODE,
    }

    if p1 and p1.Parent then teleportStartRE:FireClient(p1, payload1) end
    if p2 and p2.Parent then teleportStartRE:FireClient(p2, payload2) end

    SignalBus:Fire(Enums.Signal.TeleportInitiated, matchId, p1, p2, queueType)

    -- 3. Execute Transfer or Studio Simulation
    local isStudio = RunService:IsStudio() or GameConfig.TELEPORT.STUDIO_SIMULATION_MODE
    local loadTime = GameConfig.TELEPORT.SIMULATED_LOAD_TIME or 4.5

    if isStudio then
        -- Studio Simulation Mode: Simulate loading sequence and launch local match instance
        print(("[TeleportManager] [STUDIO SIMULATION] Teleporting %s & %s to match %s..."):format(
            p1 and p1.Name or "P1", p2 and p2.Name or "P2", matchId))

        task.delay(loadTime, function()
            local mm = getMatchManager()
            if mm then
                local matchMode = Enums.MatchMode.RANKED_1V1
                if queueType == Enums.QueueType.Team2v2 then matchMode = Enums.MatchMode.TEAM_2V2
                elseif queueType == Enums.QueueType.Team3v3 then matchMode = Enums.MatchMode.TEAM_3V3 end
                mm.startSimulatedMatch(matchId, matchMode, { p1, p2 }, nil)
            else
                -- If MatchManager not present, complete transition cleanly
                if psm then
                    if p1 and p1.Parent then psm.setState(p1, Enums.PlayerState.InMatch) end
                    if p2 and p2.Parent then psm.setState(p2, Enums.PlayerState.InMatch) end
                end
            end
        end)
    else
        -- Live Server Mode: Roblox TeleportService
        local teleportOptions = Instance.new("TeleportOptions")
        teleportOptions.ReservedServerAccessCode = reservationData.AccessCode
        teleportOptions:SetTeleportData({
            MatchId   = matchId,
            QueueType = queueType,
        })

        local validPlayers = {}
        if p1 and p1.Parent then table.insert(validPlayers, p1) end
        if p2 and p2.Parent then table.insert(validPlayers, p2) end

        local placeId = reservationData.PlaceId or game.PlaceId
        local ok, err = pcall(function()
            TeleportService:TeleportAsync(placeId, validPlayers, teleportOptions)
        end)

        if not ok then
            warn("[TeleportManager] TeleportAsync failed:", tostring(err))
            TeleportManager.abortTeleport(p1, p2, "Teleport transfer error")
        end
    end
end

--- Abort teleport and restore players to Idle safely
---@param p1 Player?
---@param p2 Player?
---@param reason string
function TeleportManager.abortTeleport(p1: Player?, p2: Player?, reason: string)
    local psm = getPSM()
    for _, p in ipairs({ p1, p2 }) do
        if p and p.Parent then
            if psm then psm.resetToIdle(p) end
            notifyRE:FireClient(p, {
                Title = "Teleport Error",
                Body  = reason .. ". Returned to lobby.",
                Icon  = "⚠️",
                Color = Color3.fromRGB(220, 60, 60),
            })
        end
    end
end

--- Return a player back to the main Lobby safely
---@param player Player
function TeleportManager.returnToLobby(player: Player)
    local psm = getPSM()
    if psm and player.Parent then
        psm.resetToIdle(player)
    end
    print(("[TeleportManager] %s returned to lobby state."):format(player and player.Name or "Player"))
end

-- ─── Self Register ───────────────────────────────────────────────────────────
_G.TeleportManager = TeleportManager

print("[TeleportManager] Online. Teleportation orchestrator ready.")
