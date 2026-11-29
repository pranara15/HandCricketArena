--[[
    RemoteService.server.lua
    ══════════════════════════════════════════════════════════════════
    Creates and organises every RemoteEvent and RemoteFunction under
    ReplicatedStorage.Remotes so clients can reliably find them with
    WaitForChild.

    Run order: This is the FIRST server script to run (rename priority
    to 0 in Studio, or ensure Managers/LobbyManager requires it).

    Location in Studio: ServerScriptService > Services > RemoteService
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Enums = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Constants"):WaitForChild("Enums"))

-- ─── Folder Setup ─────────────────────────────────────────────────────────────
local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not remotesFolder then
    remotesFolder = Instance.new("Folder")
    remotesFolder.Name = "Remotes"
    remotesFolder.Parent = ReplicatedStorage
end

local eventsFolder = remotesFolder:FindFirstChild("Events")
if not eventsFolder then
    eventsFolder = Instance.new("Folder")
    eventsFolder.Name = "Events"
    eventsFolder.Parent = remotesFolder
end

local functionsFolder = remotesFolder:FindFirstChild("Functions")
if not functionsFolder then
    functionsFolder = Instance.new("Folder")
    functionsFolder.Name = "Functions"
    functionsFolder.Parent = remotesFolder
end

-- ─── Create RemoteEvents ──────────────────────────────────────────────────────
local allEventNames = {
    -- Client → Server (Lobby)
    Enums.RemoteEvent.JoinQueue,
    Enums.RemoteEvent.LeaveQueue,
    Enums.RemoteEvent.InteractObject,
    Enums.RemoteEvent.MatchResponse,      -- Phase 2: client accepts/declines a match
    Enums.RemoteEvent.PartyAction,        -- Phase 2B: Invite, Accept, Leave, Disband
    Enums.RemoteEvent.PrivateMatchAction, -- Phase 2B: Create, Join Room code
    Enums.RemoteEvent.SpectateAction,    -- Phase 2B: Spectate Join/Leave
    Enums.RemoteEvent.PlayAgainRequest,  -- Phase 2B: Play Again after match end
    -- Client → Server (Phase 3: Gameplay)
    Enums.RemoteEvent.TossRequest,        -- Client calls Heads or Tails
    Enums.RemoteEvent.TossChoiceRequest,  -- Toss winner picks Bat or Bowl
    Enums.RemoteEvent.NumberSubmit,       -- Player submits number 1-6 each ball
    Enums.RemoteEvent.ForfeitMatchRequest,-- Client quits mid-match
    -- Client → Server (Phase 4: Progression)
    Enums.RemoteEvent.ClaimDailyReward,
    Enums.RemoteEvent.ClaimMission,
    Enums.RemoteEvent.PurchaseItem,
    Enums.RemoteEvent.EquipItem,
    Enums.RemoteEvent.UnequipItem,

    -- Server → Client (Lobby)
    Enums.RemoteEvent.QueueStatusUpdate,
    Enums.RemoteEvent.AreaEntered,
    Enums.RemoteEvent.NotificationPush,
    Enums.RemoteEvent.LeaderboardUpdate,
    Enums.RemoteEvent.NPCBubbleUpdate,
    Enums.RemoteEvent.LightingPresetSync,
    Enums.RemoteEvent.MatchFound,         -- Phase 2: match pair notification
    Enums.RemoteEvent.MatchDeclined,      -- Phase 2: one player declined
    Enums.RemoteEvent.PlayerStateSync,    -- Phase 2: server → client state sync
    Enums.RemoteEvent.TeleportStart,     -- Phase 2B: triggers client loading screen
    Enums.RemoteEvent.MatchFeedUpdate,   -- Phase 2B: updates stadium LED displays
    Enums.RemoteEvent.MatchEnd,          -- Phase 2B: displays match results screen
    -- Server → Client (Phase 3: Gameplay)
    Enums.RemoteEvent.MatchIntroStart,   -- Triggers VS intro screen
    Enums.RemoteEvent.TossResult,        -- Toss outcome
    Enums.RemoteEvent.MatchStateSync,    -- Full state sync
    Enums.RemoteEvent.BallResult,        -- Per-ball resolution
    Enums.RemoteEvent.InningsBreak,      -- Innings break trigger
    Enums.RemoteEvent.MatchResult,       -- Final result payload
    Enums.RemoteEvent.PlayerAnimUpdate,  -- Animation broadcast
    Enums.RemoteEvent.CountdownTick,     -- Ball countdown ticks
    -- Server → Client (Phase 4: Progression)
    Enums.RemoteEvent.ProfileUpdated,
    Enums.RemoteEvent.MatchRewardData,
    Enums.RemoteEvent.DailyRewardData,
    Enums.RemoteEvent.AchievementUnlocked,
    Enums.RemoteEvent.MissionUpdated,
    Enums.RemoteEvent.LevelUp,
    Enums.RemoteEvent.NotifyProgression,
    -- Phase 5: Team Matchmaking & Matches
    Enums.RemoteEvent.TeamReadyToggle,
    Enums.RemoteEvent.TeamCommunication,
    Enums.RemoteEvent.TeamMatchFound,
    Enums.RemoteEvent.TeamReadyUpdate,
    Enums.RemoteEvent.TeamMatchStart,
    Enums.RemoteEvent.TeamScoreUpdate,
    Enums.RemoteEvent.TeamCommunicationBroadcast,
    -- Phase 5: Ranked & Seasons
    Enums.RemoteEvent.RankUpdate,
    Enums.RemoteEvent.SeasonData,
    -- Phase 5: Private Rooms
    Enums.RemoteEvent.PrivateRoomAction,
    Enums.RemoteEvent.PrivateRoomData,
    -- Phase 6: Monetization & Rewards
    Enums.RemoteEvent.PromptRobuxPurchase,   -- Client → Server: request Robux purchase prompt
    Enums.RemoteEvent.RobuxPurchaseResult,   -- Server → Client: purchase outcome
    Enums.RemoteEvent.VIPStatusUpdate,       -- Server → Client: VIP/boost status
    Enums.RemoteEvent.BattlePassUpdate,      -- Server → Client: battle pass progress (stub)
    Enums.RemoteEvent.SpinWheelResult,       -- Server → Client: spin outcome broadcast
    Enums.RemoteEvent.PreviewCosmetic,       -- Client-side preview event
    -- Phase 7: Club System
    Enums.RemoteEvent.ClubAction,            -- Client → Server: club management actions
    Enums.RemoteEvent.ClubData,              -- Server → Client: push club state
    Enums.RemoteEvent.ClubInvite,            -- Server → Client: club invite notification
    -- Phase 7: Event System
    Enums.RemoteEvent.EventAction,           -- Client → Server: claim event reward
    Enums.RemoteEvent.EventData,             -- Server → Client: push event state
    -- Phase 7: Social Systems
    Enums.RemoteEvent.HallOfFameData,        -- Server → Client: push Hall of Fame
    Enums.RemoteEvent.AnnouncementBroadcast, -- Server → Client: community announcement
    Enums.RemoteEvent.GlobalLeaderboardUpdate,-- Server → Client: global leaderboard push
    -- Phase 7: Spectator
    Enums.RemoteEvent.SpectatorCycleRequest, -- Client → Server: cycle spectator target
    Enums.RemoteEvent.SpectatorTargetSync,   -- Server → Client: spectator target changed
}

for _, name in ipairs(allEventNames) do
    if name and not eventsFolder:FindFirstChild(name) then
        local re    = Instance.new("RemoteEvent")
        re.Name     = name
        re.Parent   = eventsFolder
    end
end

-- ─── Create RemoteFunctions ───────────────────────────────────────────────────
local allFunctionNames = {
    Enums.RemoteFunction.GetPlayerProfile,
    Enums.RemoteFunction.GetLeaderboardData,
    Enums.RemoteFunction.GetQueueStatus,     -- Phase 2: returns queue sizes + player's queue
    Enums.RemoteFunction.GetPartyData,       -- Phase 2B: returns active party data
    Enums.RemoteFunction.GetPrivateRoomData, -- Phase 2B: returns private room info
    Enums.RemoteFunction.GetShopCatalog,     -- Phase 4: shop items
    Enums.RemoteFunction.GetInventoryData,   -- Phase 4: inventory
    Enums.RemoteFunction.GetAchievementsData,-- Phase 4: achievements
    Enums.RemoteFunction.GetMissionsData,    -- Phase 4: missions
    Enums.RemoteFunction.GetRankedData,      -- Phase 5: Returns ranked MMR, rank tier, season data
    -- Phase 6: Monetization & Rewards
    Enums.RemoteFunction.GetRobuxCatalog,    -- Returns Robux shop catalog with ownership flags
    Enums.RemoteFunction.GetVIPStatus,       -- Returns VIP status + boost flags
    Enums.RemoteFunction.GetSpinStatus,      -- Returns spin cooldown & slot data
    Enums.RemoteFunction.SpinWheel,          -- Executes server-side spin
    -- Phase 7: Social Systems
    Enums.RemoteFunction.GetClubData,        -- Returns club profile for caller's club or by clubId
    Enums.RemoteFunction.GetClubLeaderboard, -- Returns top clubs by XP
    Enums.RemoteFunction.GetEventData,       -- Returns active events + player progress
    Enums.RemoteFunction.GetHallOfFame,      -- Returns Hall of Fame records
    Enums.RemoteFunction.GetGlobalLeaderboard,-- Returns specific global LB board
}

for _, name in ipairs(allFunctionNames) do
    if name and not functionsFolder:FindFirstChild(name) then
        local rf    = Instance.new("RemoteFunction")
        rf.Name     = name
        rf.Parent   = functionsFolder
    end
end

-- ─── Wire Server-Side Handlers ────────────────────────────────────────────────
-- GetPlayerProfile — returns actual profile from ProfileManager (or target UserId)
local profileRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetPlayerProfile) :: RemoteFunction
profileRF.OnServerInvoke = function(player: Player, targetUserId: number?)
    local pm = _G.ProfileManager
    if pm then
        if targetUserId and targetUserId ~= player.UserId then
            return pm.getProfileByUserId(targetUserId)
        end
        return pm.getProfile(player)
    end
    return {
        UserId   = player.UserId,
        Username = player.DisplayName,
        Coins    = 0,
        Level    = 1,
        Wins     = 0,
        Losses   = 0,
    }
end

-- GetLeaderboardData — prefers live GlobalLeaderboardManager data,
-- falls back to placeholder rows for boards not yet populated.
local leaderboardRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetLeaderboardData) :: RemoteFunction
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("GameConfig"))

-- Map client-facing board name -> GlobalLeaderboardManager boardId
local _BOARD_ID_MAP = {
    ["Top MMR"]     = "TopMMR",
    ["Top Rank"]    = "TopRank",
    ["Most Wins"]   = "MostWins",
    ["Best Streak"] = "BestStreak",
}

leaderboardRF.OnServerInvoke = function(_player: Player, boardName: string)
    -- Prefer live data from GlobalLeaderboardManager
    local glbm = _G.GlobalLeaderboardManager
    local boardId = _BOARD_ID_MAP[boardName]
    if glbm and boardId then
        local ok, result = pcall(function()
            return glbm.getBoard(boardId)
        end)
        if ok and result and result.Entries and #result.Entries > 0 then
            return { Board = boardName, Entries = result.Entries }
        end
    end
    -- Fallback to placeholder data (pre-launch / Studio without DataStore)
    local placeholderData = GameConfig.PLACEHOLDER_BOARD_DATA[boardName] or {}
    local entries = {}
    for i, row in ipairs(placeholderData) do
        entries[i] = {
            Rank     = i,
            Username = row[1],
            Value    = row[2],
            UserId   = 0,
        }
    end
    return { Board = boardName, Entries = entries }
end

-- ─── Expose Helper (required by other server scripts) ─────────────────────────
local RemoteService = {}

function RemoteService.getEvent(name: string): RemoteEvent
    return eventsFolder:WaitForChild(name, 10) :: RemoteEvent
end

function RemoteService.getFunction(name: string): RemoteFunction
    return functionsFolder:WaitForChild(name, 10) :: RemoteFunction
end

-- Broadcast a notification to one player or all players
function RemoteService.pushNotification(player: Player | nil, data: { [string]: any })
    local re = RemoteService.getEvent(Enums.RemoteEvent.NotificationPush)
    if player then
        re:FireClient(player, data)
    else
        re:FireAllClients(data)
    end
end

-- GetQueueStatus — returns current queue sizes and the requesting player's queue
-- Delegates to QueueManager once it is online; returns safe defaults before that.
local queueStatusRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetQueueStatus) :: RemoteFunction
queueStatusRF.OnServerInvoke = function(player: Player)
    local qm = _G.QueueManager
    if qm then
        return {
            PlayerQueue  = qm.getPlayerQueue(player),
            QueueSizes   = {
                Casual     = qm.getQueueSize("Casual"),
                Ranked     = qm.getQueueSize("Ranked"),
                Tournament = qm.getQueueSize("Tournament"),
            },
        }
    end
    return { PlayerQueue = nil, QueueSizes = { Casual = 0, Ranked = 0, Tournament = 0 } }
end

-- GetPartyData — returns active party details for requesting player
local partyRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetPartyData) :: RemoteFunction
partyRF.OnServerInvoke = function(player: Player)
    local pm = _G.PartyManager
    if pm then
        return pm.getPartyData(player)
    end
    return nil
end

-- GetPrivateRoomData — returns private room details for a given room code
local roomRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetPrivateRoomData) :: RemoteFunction
roomRF.OnServerInvoke = function(player: Player, roomCode: string)
    local sr = _G.ServerRegistry
    if sr then
        return sr.getRoomData(roomCode)
    end
    return nil
end

-- GetShopCatalog — returns shop catalog
local shopCatalogRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetShopCatalog) :: RemoteFunction
shopCatalogRF.OnServerInvoke = function(player: Player)
    local sm = _G.ShopManager
    if sm then return sm.getCatalog(player) end
    return {}
end

-- GetInventoryData — returns player owned & equipped cosmetics
local inventoryRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetInventoryData) :: RemoteFunction
inventoryRF.OnServerInvoke = function(player: Player)
    local im = _G.InventoryManager
    if im then return im.getInventory(player) end
    return { Owned = {}, Equipped = {}, Favorites = {} }
end

-- GetAchievementsData — returns player achievements status
local achievementsRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetAchievementsData) :: RemoteFunction
achievementsRF.OnServerInvoke = function(player: Player)
    local am = _G.AchievementManager
    if am then return am.getAchievementsData(player) end
    return {}
end

-- GetMissionsData — returns player daily/weekly missions
local missionsRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetMissionsData) :: RemoteFunction
missionsRF.OnServerInvoke = function(player: Player)
    local mm = _G.MissionManager
    if mm then return mm.getMissionsData(player) end
    return { Daily = {}, Weekly = {} }
end

-- Make the module accessible to other server scripts that require it
_G.RemoteService = RemoteService

-- ─── Phase 6: Monetization Remote Functions ───────────────────────────────────

-- GetRobuxCatalog — returns Robux shop items with ownership flags
local robuxCatalogRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetRobuxCatalog) :: RemoteFunction
robuxCatalogRF.OnServerInvoke = function(player: Player)
    local mm = _G.MonetizationManager
    if mm then return mm.getRobuxCatalog(player) end
    return { CoinBundles = {}, RobuxCosmetics = {}, Gamepasses = {} }
end

-- GetVIPStatus — returns VIP / boost status for the requesting player
local vipStatusRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetVIPStatus) :: RemoteFunction
vipStatusRF.OnServerInvoke = function(player: Player)
    local mm = _G.MonetizationManager
    if mm then return mm.getVIPStatus(player) end
    return { IsVIP = false, HasCoinBoost = false, HasXPBoost = false }
end

-- ─── Phase 7: Social System Remote Functions ──────────────────────────────────

-- GetClubData — returns club data for the calling player's club, or by clubId
local getClubDataRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetClubData) :: RemoteFunction
getClubDataRF.OnServerInvoke = function(player: Player, clubId: string?)
    local cm = _G.ClubManager
    if cm then
        if clubId then
            return cm.getClubData(clubId)
        end
        return cm.getPlayerClubData(player)
    end
    return nil
end

-- GetClubLeaderboard — returns top clubs sorted by XP
local getClubLbRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetClubLeaderboard) :: RemoteFunction
getClubLbRF.OnServerInvoke = function(_player: Player, boardType: string?)
    local glbm = _G.GlobalLeaderboardManager
    if glbm then
        return glbm.getBoard(boardType or "ClubXP")
    end
    return { Entries = {} }
end

-- GetEventData — returns active events + calling player's progress
local getEventDataRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetEventData) :: RemoteFunction
getEventDataRF.OnServerInvoke = function(player: Player)
    local em = _G.EventManager
    if em then
        return em.getEventDataForPlayer(player)
    end
    return { Events = {} }
end

-- GetHallOfFame — returns Hall of Fame records
local getHoFRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetHallOfFame) :: RemoteFunction
getHoFRF.OnServerInvoke = function(_player: Player, seasonId: string?)
    local glbm = _G.GlobalLeaderboardManager
    if glbm then
        return glbm.getHallOfFame(seasonId)
    end
    return {}
end

-- GetGlobalLeaderboard — returns a specific global leaderboard board
local getGlobalLbRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetGlobalLeaderboard) :: RemoteFunction
getGlobalLbRF.OnServerInvoke = function(_player: Player, boardId: string)
    local glbm = _G.GlobalLeaderboardManager
    if glbm then
        return glbm.getBoard(boardId)
    end
    return { Entries = {} }
end

print("[RemoteService] All remotes created.")
