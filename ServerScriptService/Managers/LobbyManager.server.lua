--[[
    LobbyManager.server.lua
    ══════════════════════════════════════════════════════════════════
    THE MAIN SERVER ORCHESTRATOR for Hand Cricket Arena Phase 1.

    Execution order:
    1.  Wait for RemoteService to finish creating all remotes.
    2.  Create the Workspace/Lobby folder hierarchy.
    3.  Call each builder module in dependency order.
    4.  Start NPCManager (spawn all NPCs).
    5.  Start EnvironmentManager (day/night cycle, post-processing).
    6.  Start LeaderboardManager (billboard boards + broadcast loop).
    7.  Listen for Players.PlayerAdded to:
          a. Sync lighting preset to new client.
          b. Send welcome notification.
          c. Push leaderboard data.
    8.  Place a global background music sound in the SoundService.

    This script runs once at server start. Do NOT put per-player
    logic here; use the Player.CharacterAdded path.

    Location in Studio: ServerScriptService > Managers > LobbyManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

-- ─── Service Imports ──────────────────────────────────────────────────────────
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players            = game:GetService("Players")
local SoundService       = game:GetService("SoundService")
local Workspace          = game:GetService("Workspace")

-- ─── Shared Module Imports ────────────────────────────────────────────────────
local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SoundUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("SoundUtil"))

-- ─── Ensure Remotes Folder & All Remote Instances Exist ────────────────────────
local function getOrCreateFolder(parent, name)
    local f = parent:FindFirstChild(name)
    if not f then
        f = Instance.new("Folder")
        f.Name = name
        f.Parent = parent
    end
    return f
end

local remotesFolder   = getOrCreateFolder(ReplicatedStorage, "Remotes")
local eventsFolder    = getOrCreateFolder(remotesFolder, "Events")
local functionsFolder = getOrCreateFolder(remotesFolder, "Functions")

-- Instantiate all defined RemoteEvents if not already present
for _, name in pairs(Enums.RemoteEvent or {}) do
    if not eventsFolder:FindFirstChild(name) then
        local re = Instance.new("RemoteEvent")
        re.Name = name
        re.Parent = eventsFolder
    end
end

-- Instantiate all defined RemoteFunctions if not already present
for _, name in pairs(Enums.RemoteFunction or {}) do
    if not functionsFolder:FindFirstChild(name) then
        local rf = Instance.new("RemoteFunction")
        rf.Name = name
        rf.Parent = functionsFolder
    end
end

local notifyRE   = eventsFolder:WaitForChild(Enums.RemoteEvent.NotificationPush, 10) :: RemoteEvent
local lbUpdateRE = eventsFolder:WaitForChild(Enums.RemoteEvent.LeaderboardUpdate, 10) :: RemoteEvent

print("[LobbyManager] Remotes confirmed & verified. Building lobby...")

-- ─── Builder Imports ──────────────────────────────────────────────────────────
-- All builders live in ServerScriptService/Builders/
local Builders             = ServerScriptService:WaitForChild("Builders")
local LobbyIslandBuilder   = require(Builders:WaitForChild("LobbyIslandBuilder"))
local BoundaryDomeBuilder  = require(Builders:WaitForChild("BoundaryDomeBuilder"))
local SpawnAreaBuilder     = require(Builders:WaitForChild("SpawnAreaBuilder"))
local CentralPlazaBuilder  = require(Builders:WaitForChild("CentralPlazaBuilder"))
local QueueAreaBuilder     = require(Builders:WaitForChild("QueueAreaBuilder"))
local SocialAreaBuilder    = require(Builders:WaitForChild("SocialAreaBuilder"))
local PracticeAreaBuilder  = require(Builders:WaitForChild("PracticeAreaBuilder"))
local ShopAreaBuilder      = require(Builders:WaitForChild("ShopAreaBuilder"))
local LuckySpinAreaBuilder = require(Builders:WaitForChild("LuckySpinAreaBuilder"))
local TournamentGateBuilder = require(Builders:WaitForChild("TournamentGateBuilder"))
local StadiumBuilder       = require(Builders:WaitForChild("StadiumBuilder"))
local DecorationBuilder    = require(Builders:WaitForChild("DecorationBuilder"))

-- ─── Manager API (Scripts self-register into _G on startup) ──────────────
-- Managers are required lazily at call-time because they may not yet have
-- finished running when LobbyManager starts (scripts run in parallel).
local function callManager(name: string, method: string, ...)
    local mgr = _G[name]
    if mgr and type(mgr[method]) == "function" then
        mgr[method](...)
    end
end

-- ─── Create Workspace Hierarchy ───────────────────────────────────────────────
local lobbyFolder          = Instance.new("Folder")
lobbyFolder.Name           = "Lobby"
lobbyFolder.Parent         = Workspace

print("[LobbyManager] Lobby folder created. Running builders...")

-- ─── Build World (in dependency order) ────────────────────────────────────────
-- Each builder returns immediately after parenting all Parts.
-- Builders are sync so world is fully ready before players arrive.

-- Step 0: Master Continuous Grass Island Foundation
LobbyIslandBuilder.build(lobbyFolder, GameConfig)
print("[LobbyManager] ✓ Master grass foundation & island terraces")

-- Step 0.5: Monumental Arena Boundary Dome & Sky Canopy
BoundaryDomeBuilder.build(lobbyFolder, GameConfig)
print("[LobbyManager] ✓ Arena boundary dome & containment canopy")

SpawnAreaBuilder.build(lobbyFolder, GameConfig)
print("[LobbyManager] ✓ Spawn area")

CentralPlazaBuilder.build(lobbyFolder, GameConfig)
print("[LobbyManager] ✓ Central plaza + fountain")

QueueAreaBuilder.build(lobbyFolder, GameConfig)
print("[LobbyManager] ✓ Queue area (3 stations)")

SocialAreaBuilder.build(lobbyFolder, GameConfig)
print("[LobbyManager] ✓ Social plaza")

PracticeAreaBuilder.build(lobbyFolder, GameConfig)
print("[LobbyManager] ✓ Practice nets")

ShopAreaBuilder.build(lobbyFolder, GameConfig)
print("[LobbyManager] ✓ Shop")

LuckySpinAreaBuilder.build(lobbyFolder, GameConfig)
print("[LobbyManager] ✓ Lucky spin area")

TournamentGateBuilder.build(lobbyFolder, GameConfig)
print("[LobbyManager] ✓ Tournament gate")

StadiumBuilder.build(lobbyFolder, GameConfig)
print("[LobbyManager] ✓ Background stadium")

-- NPCs before decorations so trees don't overlap NPC spots
callManager("NPCManager", "spawnAll", lobbyFolder)
print("[LobbyManager] ✓ NPCs spawned")

-- Leaderboard boards (must come after lobby folder exists)
callManager("LeaderboardManager", "buildBoards", lobbyFolder)
print("[LobbyManager] ✓ Leaderboard boards")

-- Decorations last (trees, balloons, banners, paths)
DecorationBuilder.build(lobbyFolder, GameConfig)
print("[LobbyManager] ✓ Decorations")

-- ─── Environment ──────────────────────────────────────────────────────────────
callManager("EnvironmentManager", "applyPostProcessing")
callManager("EnvironmentManager", "spawnClouds",         lobbyFolder)
callManager("EnvironmentManager", "startDayCycle")
callManager("EnvironmentManager", "buildStadiumLights",  lobbyFolder)  -- floodlight towers
callManager("EnvironmentManager", "buildAudience",       lobbyFolder)  -- cheering crowd
print("[LobbyManager] ✓ Environment running")


-- ─── Leaderboard Broadcast ────────────────────────────────────────────────────
callManager("LeaderboardManager", "startBroadcast")
print("[LobbyManager] ✓ Leaderboard broadcast started")

-- ─── Background Music (plays server-side, streamed to all) ────────────────────
local bgMusic = SoundUtil.create(SoundService, GameConfig.AUDIO.BgMusic, "LobbyBGM")

local rawPlaylist = GameConfig.AUDIO.BgMusicPlaylist or { "rbxassetid://142376088" }
local playlist: { { Title: string, Id: string } } = {}

for _, item in ipairs(rawPlaylist) do
    if type(item) == "string" and item ~= "" then
        table.insert(playlist, { Title = "Track " .. (#playlist + 1), Id = item })
    elseif type(item) == "table" and item.Id and item.Id ~= "" then
        table.insert(playlist, { Title = item.Title or ("Track " .. (#playlist + 1)), Id = item.Id })
    end
end

if #playlist == 0 then
    table.insert(playlist, { Title = "Arena Anthem", Id = "rbxassetid://142376088" })
end

if #playlist == 1 then
    -- Single track: loop smoothly and natively without repeated remote requests
    bgMusic.Looped = true
    bgMusic.SoundId = playlist[1].Id
    SoundUtil.play(bgMusic, 2.0)
    print(string.format("[LobbyManager] 🎵 Looping Background Music: %s (%s)", playlist[1].Title, playlist[1].Id))
else
    -- Multi-track playlist: shuffle continuously
    bgMusic.Looped = false
    local lastTrackIndex = 0
    local function getNextTrack(): { Title: string, Id: string }
        local idx = math.random(1, #playlist)
        while idx == lastTrackIndex do
            idx = math.random(1, #playlist)
        end
        lastTrackIndex = idx
        return playlist[idx]
    end

    task.spawn(function()
        while true do
            local track = getNextTrack()
            if track and track.Id and track.Id ~= "" then
                bgMusic.SoundId = track.Id
                SoundUtil.play(bgMusic, 2.0)
                print(string.format("[LobbyManager] 🎵 Shuffled BGM: %s (%s)", track.Title, track.Id))

                local ended = false
                local conn: RBXScriptConnection?
                conn = bgMusic.Ended:Connect(function()
                    ended = true
                end)

                local startTime = os.clock()
                local maxWait = 360 -- 6 minutes maximum duration safeguard

                while not ended do
                    task.wait(1.0)
                    -- If sound failed to load or stopped early, skip to next song
                    if not bgMusic.IsPlaying and (os.clock() - startTime > 4) then
                        print("[LobbyManager] ⏭️ Moving to next track in playlist...")
                        break
                    end
                    if (os.clock() - startTime) >= maxWait then
                        break
                    end
                end

                if conn then
                    conn:Disconnect()
                    conn = nil
                end
            end
            task.wait(1.0)
        end
    end)
end

-- ─── Player Join / Leave Handling ─────────────────────────────────────────────
callManager("ProfileManager", "startAutoSave")

local function onPlayerAdded(player: Player)
    print("[LobbyManager] Player joined:", player.Name)

    -- 1. Load Player Profile from DataStore
    callManager("ProfileManager", "loadProfile", player)

    -- 2. Check Missions & Daily Login Rewards
    callManager("MissionManager", "checkAndRefreshMissions", player)

    -- Sync lighting preset to this client
    callManager("EnvironmentManager", "syncNewPlayer", player)

    -- Push leaderboard data to this client (first load)
    task.delay(2, function()
        if not player.Parent then return end
        for boardName, _ in pairs(GameConfig.PLACEHOLDER_BOARD_DATA) do
            local entries = {}
            for i, row in ipairs(GameConfig.PLACEHOLDER_BOARD_DATA[boardName]) do
                entries[i] = { Rank = i, Username = row[1], Value = row[2], UserId = 0 }
            end
            lbUpdateRE:FireClient(player, { Board = boardName, Entries = entries })
        end
    end)

    -- Welcome notification & daily reward check (slight delay so client HUD is ready)
    task.delay(3.5, function()
        if not player.Parent then return end
        notifyRE:FireClient(player, {
            Title = "Welcome, " .. player.DisplayName .. "! 🏏",
            Body  = "Season 1 is active! Earn XP & Coins by playing.",
            Icon  = "🎉",
        })

        -- Check Daily Reward
        local rm = _G.RewardManager
        if rm then
            local status = rm.checkDailyRewardStatus(player)
            if not status.ClaimedToday then
                local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                if remotes then
                    local events = remotes:FindFirstChild("Events")
                    if events then
                        local re = events:FindFirstChild(Enums.RemoteEvent.DailyRewardData) :: RemoteEvent?
                        if re then
                            re:FireClient(player, status)
                        end
                    end
                end
            end
        end
    end)
end

local function onPlayerRemoving(player: Player)
    print("[LobbyManager] Player left:", player.Name)
    callManager("QueueManager", "cleanup", player)
    callManager("ProfileManager", "unloadProfile", player)
end

-- Hook players already in server (Studio test start)
for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(onPlayerAdded, player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

print("[LobbyManager] ═══ All lobby systems ONLINE ═══")
