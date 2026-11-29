local target = game.ReplicatedStorage.Shared.Constants.Enums
if not target then
    local parent = game.ReplicatedStorage.Shared.Constants
    target = Instance.new("ModuleScript")
    target.Name = "Enums"
    target.Parent = parent
end
target.Source = [====[
--[[
    Enums.lua
    ══════════════════════════════════════════════════════════════════
    All game-wide enumerations for Hand Cricket Arena.
    Import this wherever you need a guaranteed constant string.
    Never use raw string literals for these values in game code.

    Location in Studio: ReplicatedStorage > Shared > Constants > Enums
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local Enums = {}

-- ─── Queue Types ──────────────────────────────────────────────────────────────
-- Phase 5: Casual removed. Ranked 1v1 + Team2v2 + Team3v3 are the live modes.
-- Tournament kept as a future-ready stub (not presented to players yet).
Enums.QueueType = {
    Ranked     = "Ranked",      -- Solo ranked 1v1 with MMR
    Team2v2    = "Team2v2",     -- Team Quick Match 2v2 (non-ranked)
    Team3v3    = "Team3v3",     -- Team Quick Match 3v3 (non-ranked)
    Tournament = "Tournament",  -- Future tournament (stub only)
}

-- ─── Match Modes ──────────────────────────────────────────────────────────────
-- Centralized match mode identifiers used by MatchManager, TeamManager, and
-- CricketGameplayService to determine game rules without hard-coded strings.
Enums.MatchMode = {
    RANKED_1V1 = "RANKED_1V1",  -- Ranked solo 1v1 with MMR
    TEAM_2V2   = "TEAM_2V2",    -- Non-ranked team 2v2
    TEAM_3V3   = "TEAM_3V3",    -- Non-ranked team 3v3
    PRACTICE   = "PRACTICE",    -- Practice vs CPU bot (no competitive stats)
}

-- ─── Rank Tiers ───────────────────────────────────────────────────────────────
-- Server-authoritative rank tiers computed from MMR by RankedManager.
-- Clients receive rank tier string; never self-compute rank.
Enums.RankTier = {
    Bronze   = "Bronze",
    Silver   = "Silver",
    Gold     = "Gold",
    Platinum = "Platinum",
    Diamond  = "Diamond",
    Master   = "Master",
    Champion = "Champion",
}

-- ─── Team Status ──────────────────────────────────────────────────────────────
Enums.TeamStatus = {
    Forming  = "Forming",   -- Being assembled by matchmaker
    Ready    = "Ready",     -- All players confirmed ready
    Batting  = "Batting",   -- Currently batting this innings
    Bowling  = "Bowling",   -- Currently bowling this innings
    Finished = "Finished",  -- Match complete
}

-- ─── Player States ─────────────────────────────────────────────────────────────
-- Authoritative on the server; synced to each client via PlayerStateSync event.
-- Transitions are validated by PlayerStateManager before applying.
Enums.PlayerState = {
    Idle             = "Idle",            -- In lobby, not doing anything special
    ExploringLobby   = "ExploringLobby",  -- Moving around the lobby freely
    ViewingShop      = "ViewingShop",     -- Shop panel open
    Practicing       = "Practicing",      -- In practice nets
    InQueue          = "InQueue",         -- Actively waiting in a matchmaking queue
    MatchFound       = "MatchFound",      -- Match paired, waiting for accept/decline
    AcceptingMatch   = "AcceptingMatch",  -- Player clicked Accept, waiting for opponent
    TeamReady        = "TeamReady",       -- In team ready screen before team match
    TeleportPending  = "TeleportPending", -- Both accepted; teleport will happen
    InMatch          = "InMatch",         -- Currently inside a match server/instance
    Spectating       = "Spectating",      -- Watching an ongoing match
    Disconnected     = "Disconnected",    -- Player disconnecting / cleanup in progress
}

-- ─── Server Types ─────────────────────────────────────────────────────────────
Enums.ServerType = {
    Lobby       = "Lobby",
    Match       = "Match",
    Tournament  = "Tournament",
    PrivateRoom = "PrivateRoom",
    Reserved    = "Reserved",
}

-- ─── Party Roles ──────────────────────────────────────────────────────────────
Enums.PartyRole = {
    Leader = "Leader",
    Member = "Member",
}

-- ─── Room States ──────────────────────────────────────────────────────────────
Enums.RoomState = {
    Waiting  = "Waiting",
    Starting = "Starting",
    InMatch  = "InMatch",
    Closed   = "Closed",
}

-- ─── Private Room Mode ────────────────────────────────────────────────────────
Enums.PrivateRoomMode = {
    Private2v2 = "Private2v2",
    Private3v3 = "Private3v3",
}

-- ─── NPC Types ────────────────────────────────────────────────────────────────
Enums.NPCType = {
    Coach      = "Coach",
    Shopkeeper = "Shopkeeper",
    Mascot     = "Mascot",
    Champion   = "Champion",
}

-- ─── Lobby Zones ──────────────────────────────────────────────────────────────
Enums.AreaZone = {
    Spawn      = "Spawn",
    Plaza      = "Plaza",
    Queue      = "Queue",
    Social     = "Social",
    Practice   = "Practice",
    Shop       = "Shop",
    LuckySpin  = "LuckySpin",
    Tournament = "Tournament",
    Stadium    = "Stadium",
}

-- ─── Animation Types ──────────────────────────────────────────────────────────
Enums.AnimationType = {
    -- Lobby
    Idle         = "Idle",
    Wave         = "Wave",
    Cheer        = "Cheer",
    Swing        = "Swing",
    -- Phase 3: Match
    BattingStance   = "BattingStance",
    BowlingStance   = "BowlingStance",
    BatHit          = "BatHit",
    WicketReaction  = "WicketReaction",
    Celebration     = "Celebration",
    Disappointed    = "Disappointed",
    Victory         = "Victory",
    Defeat          = "Defeat",
    UmpireOut       = "UmpireOut",
}

-- ─── Match Phases (Phase 3) ────────────────────────────────────────────────────
Enums.MatchPhase = {
    Intro        = "Intro",        -- Player introduction VS screen
    Toss         = "Toss",         -- Coin toss happening
    TossChoice   = "TossChoice",   -- Toss winner picks Bat or Bowl
    TeamReady    = "TeamReady",    -- Team ready screen (team modes only)
    FirstInnings = "FirstInnings", -- First innings batting
    InningsBreak = "InningsBreak", -- Break between innings
    SecondInnings= "SecondInnings",-- Second innings batting / chase
    Finished     = "Finished",     -- Match concluded
}

-- ─── Lighting Presets ─────────────────────────────────────────────────────────
Enums.LightingPreset = {
    Day    = "Day",
    Sunset = "Sunset",
    Night  = "Night",
}

-- ─── Rarity ───────────────────────────────────────────────────────────────────
Enums.Rarity = {
    Common    = "Common",
    Rare      = "Rare",
    Epic      = "Epic",
    Legendary = "Legendary",
    Mythic    = "Mythic",
    Limited   = "Limited",
}

-- ─── Cosmetic Categories ──────────────────────────────────────────────────────
Enums.CosmeticCategory = {
    CricketBat      = "CricketBat",
    BallSkin        = "BallSkin",
    Celebration     = "Celebration",
    Emote           = "Emote",
    Title           = "Title",
    Nameplate       = "Nameplate",
    ProfileFrame    = "ProfileFrame",
    LobbyEffect     = "LobbyEffect",
    StadiumTheme    = "StadiumTheme",
    -- Phase 6: Monetization
    VIPExclusive    = "VIPExclusive",     -- Unlocked only via VIP gamepass detection
    BattlePassReward= "BattlePassReward", -- Tied to Battle Pass tiers (stub)
}

-- ─── Toss Calls (Phase 3) ──────────────────────────────────────────────────────
Enums.TossCall = {
    Heads = "Heads",
    Tails = "Tails",
}

-- ─── Batting Roles (Phase 3) ───────────────────────────────────────────────────
Enums.BattingRole = {
    Batter = "Batter",
    Bowler = "Bowler",
}

-- ─── Crowd Reactions (Phase 3) ────────────────────────────────────────────────
Enums.CrowdReaction = {
    SmallCheer  = "SmallCheer",
    BigCheer    = "BigCheer",
    Groan       = "Groan",
    Applause    = "Applause",
    WicketGroan = "WicketGroan",
    Victory     = "Victory",
}

-- ─── Special Moments (Phase 3) ────────────────────────────────────────────────
Enums.SpecialMoment = {
    Milestone25   = "Milestone25",
    Milestone50   = "Milestone50",
    Milestone75   = "Milestone75",
    Milestone100  = "Milestone100",
    LastBall      = "LastBall",
    SuccessfulChase = "SuccessfulChase",
    LowDefense    = "LowDefense",
    MatchPoint    = "MatchPoint",
}

-- ─── Remote Event Names ───────────────────────────────────────────────────────
-- Used to create instances in RemoteService and retrieve them on clients/server.
Enums.RemoteEvent = {
    -- Client → Server (Lobby)
    JoinQueue          = "JoinQueue",
    LeaveQueue         = "LeaveQueue",
    InteractObject     = "InteractObject",
    MatchResponse      = "MatchResponse",     -- Client accepts or declines a found match
    PartyAction        = "PartyAction",       -- Invite, Accept, Leave, Disband, Ready
    PrivateMatchAction = "PrivateMatchAction",-- Create, Join Room
    PrivateRoomAction  = "PrivateRoomAction", -- Phase 5: Create/Join/Leave private 2v2 or 3v3
    SpectateAction     = "SpectateAction",    -- JoinSpectate, LeaveSpectate
    PlayAgainRequest   = "PlayAgainRequest",  -- Request rematch after match end
    TeamReadyToggle    = "TeamReadyToggle",   -- Phase 5: Player toggles ready in team ready screen
    TeamCommunication  = "TeamCommunication", -- Phase 5: Client sends quick-chat to team

    -- Client → Server (Phase 3: Gameplay)
    TossRequest        = "TossRequest",       -- Player calls Heads or Tails
    TossChoiceRequest  = "TossChoiceRequest", -- Toss winner picks Bat or Bowl
    NumberSubmit       = "NumberSubmit",      -- Player submits their number (1-6)
    ForfeitMatchRequest= "ForfeitMatchRequest",-- Player quits mid-match

    -- Client → Server (Phase 4: Progression)
    ClaimDailyReward   = "ClaimDailyReward",  -- Claim today's daily login reward
    ClaimMission       = "ClaimMission",      -- Claim completed mission reward
    PurchaseItem       = "PurchaseItem",      -- Purchase shop cosmetic
    EquipItem          = "EquipItem",         -- Equip owned cosmetic
    UnequipItem        = "UnequipItem",       -- Unequip equipped cosmetic

    -- Client → Server (Phase 6: Monetization)
    PromptRobuxPurchase = "PromptRobuxPurchase", -- Client requests server to prompt a Robux purchase

    -- Server → Client (Lobby)
    QueueStatusUpdate  = "QueueStatusUpdate", -- Queue position, wait time, size
    AreaEntered        = "AreaEntered",
    NotificationPush   = "NotificationPush",
    LeaderboardUpdate  = "LeaderboardUpdate",
    NPCBubbleUpdate    = "NPCBubbleUpdate",
    LightingPresetSync = "LightingPresetSync",
    MatchFound         = "MatchFound",        -- Sent when two players are paired (1v1)
    MatchDeclined      = "MatchDeclined",     -- Sent to both when one declines
    PlayerStateSync    = "PlayerStateSync",   -- Server → client state synchronisation
    TeleportStart      = "TeleportStart",     -- Sent to trigger client loading screen
    MatchFeedUpdate    = "MatchFeedUpdate",   -- Broadcasts live score & match updates for stadium LEDs

    -- Phase 5: Team Match Signals (Server → Client)
    TeamMatchFound     = "TeamMatchFound",    -- Fired when team match is assembled (all players)
    TeamReadyUpdate    = "TeamReadyUpdate",   -- Ready state of all players in team lobby
    TeamMatchStart     = "TeamMatchStart",    -- Fires when team match officially begins
    TeamScoreUpdate    = "TeamScoreUpdate",   -- Live team score sync during match
    TeamCommunicationBroadcast = "TeamCommunicationBroadcast", -- Relay quick-chat to teammates only

    -- Phase 5: Ranked & Season (Server → Client)
    RankUpdate         = "RankUpdate",        -- MMR + rank tier change after ranked match
    SeasonData         = "SeasonData",        -- Season info sync (id, end time, player stats)

    -- Phase 5: Private Room (Server → Client)
    PrivateRoomData    = "PrivateRoomData",   -- Room code, members, mode, ready state

    MatchEnd           = "MatchEnd",          -- Fired at match conclusion to show results screen

    -- Server → Client (Phase 3: Gameplay)
    MatchIntroStart    = "MatchIntroStart",   -- Triggers player intro VS screen
    TossResult         = "TossResult",        -- Coin toss outcome + who won
    MatchStateSync     = "MatchStateSync",    -- Full authoritative match state sync
    BallResult         = "BallResult",        -- Per-ball resolution (runs / OUT)
    InningsBreak       = "InningsBreak",      -- Triggers innings break screen
    MatchResult        = "MatchResult",       -- Full final results payload
    PlayerAnimUpdate   = "PlayerAnimUpdate",  -- Tell clients which animation to play
    CountdownTick      = "CountdownTick",     -- Per-second ball countdown

    -- Server → Client (Phase 4: Progression)
    ProfileUpdated     = "ProfileUpdated",    -- Full/delta profile update to client
    MatchRewardData    = "MatchRewardData",   -- Animated post-match reward payload
    DailyRewardData    = "DailyRewardData",   -- Daily reward status & claim payload
    AchievementUnlocked= "AchievementUnlocked",-- Achievement unlocked alert payload
    MissionUpdated     = "MissionUpdated",    -- Mission progress / completion update
    LevelUp            = "LevelUp",           -- Level up celebration payload
    NotifyProgression  = "NotifyProgression", -- Typed progression notification (XP, coins, item)

    -- Server → Client (Phase 6: Monetization & Rewards)
    RobuxPurchaseResult = "RobuxPurchaseResult", -- Confirms or rejects a Robux purchase
    VIPStatusUpdate     = "VIPStatusUpdate",     -- Fires when VIP pass status changes
    BattlePassUpdate    = "BattlePassUpdate",    -- Fires when Battle Pass tier progress changes
    SpinWheelResult     = "SpinWheelResult",     -- Server → Client: broadcast/sync spin wheel outcome
    PreviewCosmetic     = "PreviewCosmetic",     -- Client-side preview event
}

-- ─── Remote Function Names ────────────────────────────────────────────────────
Enums.RemoteFunction = {
    GetPlayerProfile   = "GetPlayerProfile",  -- Get own or target UserId profile
    GetLeaderboardData = "GetLeaderboardData",
    GetQueueStatus     = "GetQueueStatus",    -- Returns current queue sizes & player's queue
    GetPartyData       = "GetPartyData",      -- Returns active party details
    GetPrivateRoomData = "GetPrivateRoomData",-- Returns room info for code
    GetShopCatalog     = "GetShopCatalog",    -- Returns available shop items
    GetInventoryData   = "GetInventoryData",  -- Returns owned & equipped items
    GetAchievementsData= "GetAchievementsData",-- Returns achievement list & progress
    GetMissionsData    = "GetMissionsData",   -- Returns daily/weekly missions
    GetRankedData      = "GetRankedData",     -- Phase 5: Returns ranked MMR, rank tier, season data
    GetSpinStatus      = "GetSpinStatus",
    SpinWheel          = "SpinWheel",
}

-- ─── UI Panel IDs ─────────────────────────────────────────────────────────────
Enums.Panel = {
    HUD          = "HUD",
    Queue        = "Queue",
    Leaderboard  = "Leaderboard",
    Notification = "Notification",
    Interaction  = "InteractionPrompt",
    Profile      = "Profile",
    Shop         = "Shop",
    Inventory    = "Inventory",
    Achievements = "Achievements",
    Missions     = "Missions",
    DailyReward  = "DailyReward",
    MatchReward  = "MatchReward",
    LuckySpin    = "LuckySpin",      -- Lucky spin wheel modal
    RobuxShop    = "RobuxShop",      -- Premium Robux storefront modal
    -- Phase 5
    ModeSelect   = "ModeSelect",     -- Mode selection modal (Ranked 1v1 / 2v2 / 3v3 / Practice)
    TeamReady    = "TeamReady",      -- Team ready screen before team match
    TeamScore    = "TeamScore",      -- In-match team scoreboard
    RankUpdate   = "RankUpdate",     -- Rank change popup
    TeamComm     = "TeamComm",       -- Team quick-communication panel
    TeamResult   = "TeamResult",     -- Post-match team result screen
    PrivateRoom  = "PrivateRoom",    -- Private room creation/join panel
    Season       = "Season",         -- Season info panel
}

-- ─── Signal Bus Event Names ───────────────────────────────────────────────────
Enums.Signal = {
    -- Phase 1
    PlayerJoined           = "PlayerJoined",
    PlayerLeft             = "PlayerLeft",
    QueueJoined            = "QueueJoined",
    QueueLeft              = "QueueLeft",
    AreaEntered            = "AreaEntered",
    UIToggle               = "UIToggle",
    CameraIntroComplete    = "CameraIntroComplete",
    InteractableInRange    = "InteractableInRange",
    InteractableOutOfRange = "InteractableOutOfRange",
    NPCLineChanged         = "NPCLineChanged",
    LightingChanged        = "LightingChanged",
    -- Phase 2 — Matchmaking
    MatchFound             = "MatchFound",          -- Fired with match data table
    MatchDeclined          = "MatchDeclined",        -- Fired when opponent declines
    MatchAccepted          = "MatchAccepted",        -- Fired when both accept
    PlayerStateChanged     = "PlayerStateChanged",   -- Fired with (newState) string
    QueueTimerTick         = "QueueTimerTick",       -- Fired with {status, countdown, position, size}
    -- Phase 2B / 3 Infrastructure
    TeleportInitiated      = "TeleportInitiated",    -- Fired when teleport starts
    LoadingScreenToggle    = "LoadingScreenToggle",  -- Fired to open/close loading screen
    MatchFeedUpdated       = "MatchFeedUpdated",     -- Fired on stadium feed update
    PartyUpdated           = "PartyUpdated",         -- Fired when party members/roles change
    SpectatorUpdated       = "SpectatorUpdated",     -- Fired when spectator joins/leaves
    -- Phase 3: Gameplay (client-side internal bus)
    MatchIntroReceived     = "MatchIntroReceived",   -- VS screen data ready
    TossResultReceived     = "TossResultReceived",   -- Toss outcome received from server
    MatchStateSynced       = "MatchStateSynced",     -- Full state sync received
    BallResolved           = "BallResolved",         -- Ball result received (runs/out)
    InningsChanged         = "InningsChanged",       -- Innings break signal
    MatchEnded             = "MatchEnded",           -- Final result received
    NumberSelected         = "NumberSelected",       -- Local player chose a number
    CountdownTick          = "CountdownTick",        -- Ball timer tick (seconds remaining)
    AnimationRequest       = "AnimationRequest",     -- Play animation on a character
    CrowdReact             = "CrowdReact",           -- Trigger crowd reaction
    CommentaryFire         = "CommentaryFire",       -- Show commentary line
    SpecialMoment          = "SpecialMoment",        -- Milestone / special event
    MatchCameraMode        = "MatchCameraMode",      -- Switch match camera mode
    -- Phase 4: Progression (client internal signals)
    ProfileDataUpdated     = "ProfileDataUpdated",   -- Fired when client profile data changes
    OpenProfileCard        = "OpenProfileCard",      -- Fired to open profile card modal
    OpenShopUI             = "OpenShopUI",           -- Fired to open shop UI
    OpenInventoryUI        = "OpenInventoryUI",      -- Fired to open inventory UI
    OpenAchievementsUI     = "OpenAchievementsUI",   -- Fired to open achievements UI
    OpenMissionsUI         = "OpenMissionsUI",       -- Fired to open missions UI
    OpenDailyRewardUI      = "OpenDailyRewardUI",    -- Fired to open daily reward popup
    MatchRewardsReceived   = "MatchRewardsReceived", -- Fired when match rewards payload arrives
    -- Phase 5: Team Matchmaking & Match
    TeamMatchAssembled     = "TeamMatchAssembled",   -- Server: all team players confirmed
    TeamReadyChanged       = "TeamReadyChanged",     -- A player toggled ready in team lobby
    TeamMatchBegun         = "TeamMatchBegun",       -- Team match gameplay started
    TeamScoreUpdated       = "TeamScoreUpdated",     -- Live team score changed
    TeamCommReceived       = "TeamCommReceived",     -- Quick-chat received from teammate
    -- Phase 5: Ranked & Season
    RankChanged            = "RankChanged",          -- Player rank tier changed (promote/demote)
    SeasonReset            = "SeasonReset",          -- Season ended and stats were reset
    -- Phase 5: Private Rooms
    PrivateRoomUpdated     = "PrivateRoomUpdated",   -- Private room state changed
    -- Phase 6: Monetization & Rewards
    RobuxPurchaseComplete  = "RobuxPurchaseComplete",-- Fired when a Robux purchase is fully processed
    VIPStatusChanged       = "VIPStatusChanged",     -- Fired when local player VIP status changes
    OpenRobuxShopUI        = "OpenRobuxShopUI",      -- Signal to open the Robux shop panel
    OpenBattlePassUI       = "OpenBattlePassUI",     -- Signal to open Battle Pass panel
    OpenLuckySpinUI        = "OpenLuckySpinUI",      -- Signal to open the Lucky Spin Wheel modal
    SpinWheelCompleted     = "SpinWheelCompleted",   -- Signal when spin animation completes & reward is revealed
}

return Enums

]====]
return "Synced Enums"
