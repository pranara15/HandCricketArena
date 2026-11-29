-- Clean Phase 6 Synchronization Script (Updated with Horizontal Lucky Spin)
local results = {}
do
    local ok, target = pcall(function() return game.ReplicatedStorage.Shared.Config.GameConfig end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.ReplicatedStorage.Shared.Config end)
        if parentOk and parent then
            target = Instance.new('ModuleScript')
            target.Name = 'GameConfig'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    GameConfig.lua
    ══════════════════════════════════════════════════════════════════
    Central configuration for Hand Cricket Arena.
    All tunable values live here; no magic numbers anywhere in game
    scripts. Edit this file to adjust layout, colours, timing, or
    audio without touching game logic.

    Location in Studio: ReplicatedStorage > Shared > Config > GameConfig
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local GameConfig = {}

-- ─── Lobby Layout ─────────────────────────────────────────────────────────────
GameConfig.LOBBY_CENTER = Vector3.new(0, 0, 0)
GameConfig.LOBBY_RADIUS = 500

-- Ground
GameConfig.GROUND_SIZE      = Vector3.new(600, 2, 700)
GameConfig.GROUND_COLOR     = Color3.fromRGB(74, 117, 44)     -- cricket-pitch green
GameConfig.GROUND_MATERIAL  = Enum.Material.Grass

-- ─── Spawn Area ───────────────────────────────────────────────────────────────
GameConfig.SPAWN_POSITION       = Vector3.new(0, 1, 60)
GameConfig.SPAWN_PLATE_COLOR    = Color3.fromRGB(255, 215, 0)
GameConfig.ARCH_HEIGHT          = 18
GameConfig.ARCH_WIDTH           = 20

-- ─── Central Plaza / Fountain ─────────────────────────────────────────────────
GameConfig.PLAZA_CENTER         = Vector3.new(0, 0, -30)
GameConfig.PLAZA_RADIUS         = 30
GameConfig.FOUNTAIN_POSITION    = Vector3.new(0, 1, -30)
GameConfig.FOUNTAIN_SPIN_SPEED  = 50   -- degrees per second (cosmetic)
GameConfig.FOUNTAIN_BALL_SIZE   = 6

-- ─── Leaderboard Stands ───────────────────────────────────────────────────────
GameConfig.LEADERBOARDS = {
    { Name = "Top MMR",       Position = Vector3.new(-45, 0,  10), Icon = "🏆" },
    { Name = "Top Rank",      Position = Vector3.new(-15, 0,  10), Icon = "⭐" },
    { Name = "Most Wins",     Position = Vector3.new( 15, 0,  10), Icon = "🏅" },
    { Name = "Best Streak",   Position = Vector3.new( 45, 0,  10), Icon = "🔥" },
}

-- ─── Queue Area ───────────────────────────────────────────────────────────────
-- Phase 5: Casual removed. Ranked 1v1, Team 2v2, Team 3v3.
GameConfig.QUEUE_AREA_CENTER = Vector3.new(90, 0, -50)
GameConfig.QUEUE_STATIONS = {
    {
        Name      = "Ranked",
        QueueType = "Ranked",
        Position  = Vector3.new(70,  0.5, -50),
        Color     = Color3.fromRGB(255, 180, 0),
        GlowColor = Color3.fromRGB(255, 220, 80),
        Tag       = "QueueRanked",
        Icon      = "🏆",
        Subtitle  = "Solo Ranked · MMR Based",
    },
    {
        Name      = "2v2",
        QueueType = "Team2v2",
        Position  = Vector3.new(90,  0.5, -50),
        Color     = Color3.fromRGB(52, 180, 255),
        GlowColor = Color3.fromRGB(130, 210, 255),
        Tag       = "QueueTeam2v2",
        Icon      = "🔥",
        Subtitle  = "Team Quick Match · 2v2",
    },
    {
        Name      = "3v3",
        QueueType = "Team3v3",
        Position  = Vector3.new(110, 0.5, -50),
        Color     = Color3.fromRGB(180, 80, 255),
        GlowColor = Color3.fromRGB(210, 140, 255),
        Tag       = "QueueTeam3v3",
        Icon      = "⚡",
        Subtitle  = "Team Quick Match · 3v3",
    },
}

-- ─── Social Area ──────────────────────────────────────────────────────────────
GameConfig.SOCIAL_CENTER     = Vector3.new(-80, 0, -60)

-- ─── Practice Area ────────────────────────────────────────────────────────────
GameConfig.PRACTICE_CENTER   = Vector3.new(0, 0, -130)

-- ─── Shop Area ────────────────────────────────────────────────────────────────
GameConfig.SHOP_CENTER       = Vector3.new(-90, 0, -130)

-- ─── Lucky Spin Area ──────────────────────────────────────────────────────────
GameConfig.LUCKY_SPIN_CENTER = Vector3.new(90, 0, -130)

-- ─── Tournament Gate ──────────────────────────────────────────────────────────
GameConfig.TOURNAMENT_CENTER = Vector3.new(0, 0, -240)

-- ─── Live Match Screens ───────────────────────────────────────────────────────
GameConfig.MATCH_SCREEN_LEFT  = CFrame.new(-50, 20, -190) * CFrame.Angles(0, math.rad(15), 0)
GameConfig.MATCH_SCREEN_RIGHT = CFrame.new( 50, 20, -190) * CFrame.Angles(0, math.rad(-15), 0)

-- ─── NPC Definitions ──────────────────────────────────────────────────────────
GameConfig.NPCS = {
    {
        Name     = "Coach Rajan",
        Type     = "Coach",
        Position = Vector3.new(-18, 0, 40),
        Rotation = 25,
        HeadColor  = Color3.fromRGB(210, 170, 110),
        ShirtColor = Color3.fromRGB(30, 80, 160),
        HatColor   = Color3.fromRGB(255, 215, 0),
        Lines = {
            "Practice in the nets before competing!",
            "Train hard, play harder!",
            "Consistency wins matches!",
            "Every champion was once a beginner.",
            "The nets are open — go warm up!",
        },
    },
    {
        Name     = "Shopkeeper Dev",
        Type     = "Shopkeeper",
        Position = Vector3.new(-90, 0, -128),
        Rotation = 130,
        HeadColor  = Color3.fromRGB(220, 180, 120),
        ShirtColor = Color3.fromRGB(180, 60, 20),
        HatColor   = Color3.fromRGB(60, 40, 20),
        Lines = {
            "Legendary bats arriving soon!",
            "Check back for epic gear!",
            "Golden balls? We've got them!",
            "The best players use the best gear.",
            "Big discounts coming this season!",
        },
    },
    {
        Name     = "Mascot Bolt",
        Type     = "Mascot",
        Position = Vector3.new(18, 0, 40),
        Rotation = -25,
        HeadColor  = Color3.fromRGB(255, 220, 50),
        ShirtColor = Color3.fromRGB(255, 130, 0),
        HatColor   = Color3.fromRGB(200, 50, 50),
        Lines = {
            "Wanna play a match?",
            "Come join the arena!",
            "Champions are made here!",
            "Welcome to Hand Cricket Arena!",
            "Your rivals are waiting!",
        },
    },
    {
        Name     = "Champion Arjun",
        Type     = "Champion",
        Position = Vector3.new(0, 0, -10),
        Rotation = 0,
        HeadColor  = Color3.fromRGB(210, 170, 110),
        ShirtColor = Color3.fromRGB(180, 150, 0),
        HatColor   = Color3.fromRGB(255, 215, 0),
        Lines = {
            "Can you beat the champions?",
            "The record is yours to break!",
            "Only the greatest reach the top.",
            "Glory awaits the worthy!",
            "I've never lost a final. Can you?",
        },
    },
}

-- ─── Camera Cinematic Waypoints ───────────────────────────────────────────────
GameConfig.CAMERA_INTRO_ENABLED = true
GameConfig.CAMERA_WAYPOINTS = {
    -- Aerial overview of entire lobby
    { Position = Vector3.new(  0, 80,  150), LookAt = Vector3.new(0,  0,  -30), Duration = 2.5 },
    -- Stadium reveal (sweeping from right)
    { Position = Vector3.new( 80, 55,  -80), LookAt = Vector3.new(0,  5, -240), Duration = 3.2 },
    -- Practice area close
    { Position = Vector3.new( 40, 25, -120), LookAt = Vector3.new(0,  5, -130), Duration = 2.0 },
    -- Queue area terminal pan
    { Position = Vector3.new(130, 20,  -30), LookAt = Vector3.new(90, 5,  -50), Duration = 2.2 },
    -- Fountain swoop
    { Position = Vector3.new( 20, 18,    0), LookAt = Vector3.new(0,  5,  -30), Duration = 2.5 },
}
GameConfig.CAMERA_RETURN_DURATION = 1.2   -- tween time to snap back to player

-- ─── Lighting Presets ─────────────────────────────────────────────────────────
GameConfig.LIGHTING_PRESETS = {
    Day = {
        Ambient           = Color3.fromRGB(65, 65, 75),
        OutdoorAmbient    = Color3.fromRGB(75, 80, 95),
        Brightness        = 0.65,
        ClockTime         = 13.5,
        FogEnd            = 2000,
        FogColor          = Color3.fromRGB(180, 210, 240),
        ColorShift_Top    = Color3.fromRGB(200, 190, 170),
        ColorShift_Bottom = Color3.fromRGB(75, 100, 140),
    },
    Sunset = {
        Ambient           = Color3.fromRGB(80, 55, 45),
        OutdoorAmbient    = Color3.fromRGB(100, 65, 45),
        Brightness        = 0.60,
        ClockTime         = 18.5,
        FogEnd            = 900,
        FogColor          = Color3.fromRGB(230, 160, 100),
        ColorShift_Top    = Color3.fromRGB(190, 110, 40),
        ColorShift_Bottom = Color3.fromRGB(90, 45, 25),
    },
    Night = {
        Ambient           = Color3.fromRGB(55, 60, 80),
        OutdoorAmbient    = Color3.fromRGB(45, 50, 65),
        Brightness        = 0.55,
        ClockTime         = 22,
        FogEnd            = 1200,
        FogColor          = Color3.fromRGB(25, 30, 50),
        ColorShift_Top    = Color3.fromRGB(35, 45, 85),
        ColorShift_Bottom = Color3.fromRGB(15, 20, 40),
    },
}
GameConfig.DAY_CYCLE_DURATION = 360
GameConfig.INITIAL_LIGHTING   = "Day"

-- ─── Audio ────────────────────────────────────────────────────────────────────
GameConfig.AUDIO = {
    BgMusicPlaylist = {
        "rbxassetid://142376088",
        "rbxassetid://1837879082",
        "rbxassetid://1839843884",
        "rbxassetid://1840684666",
        "rbxassetid://1845347209",
        "rbxassetid://1837849405",
    },
    BgMusic       = { Id = "rbxassetid://142376088",  Volume = 0.25, Looped = false },
    CrowdAmbient  = { Id = "",                         Volume = 0.12, Looped = true },
    WindAmbient   = { Id = "",                         Volume = 0.06, Looped = true },
    FountainWater = { Id = "rbxassetid://1848354536", Volume = 0.18, Looped = true },
    QueueClick    = { Id = "rbxassetid://876939830",  Volume = 0.55 },
    ButtonHover   = { Id = "rbxassetid://153092315",  Volume = 0.35 },
    NotifyPop     = { Id = "rbxassetid://153092315",  Volume = 0.45 },
    -- Phase 2: Matchmaking SFX
    MatchFound    = { Id = "rbxassetid://153092315", Volume = 0.70 },
    AcceptMatch   = { Id = "rbxassetid://876939830",  Volume = 0.60 },
    DeclineMatch  = { Id = "rbxassetid://153092315",  Volume = 0.50 },
    QueueTick     = { Id = "rbxassetid://153092315",  Volume = 0.25 },
    QueueJoin     = { Id = "rbxassetid://876939830",  Volume = 0.45 },
    -- Phase 2B / 3 Audio
    TeleportWhoosh= { Id = "rbxassetid://153092315",  Volume = 0.60 },
    PartyInvite   = { Id = "rbxassetid://876939830",  Volume = 0.50 },
    MatchFeedChime= { Id = "rbxassetid://153092315",  Volume = 0.30 },
    -- Phase 5
    TeamReady     = { Id = "rbxassetid://876939830",  Volume = 0.65 },
    RankUp        = { Id = "rbxassetid://876939830",  Volume = 0.90 },
    RankDown      = { Id = "rbxassetid://153092315",  Volume = 0.60 },
    TeamComm      = { Id = "rbxassetid://153092315",  Volume = 0.40 },
}

-- ─── Match Mode Configuration ─────────────────────────────────────────────────
-- Centralized match mode definitions. Used by MatchmakingService, TeamManager,
-- CricketGameplayService, and MatchManager.
-- Practice is NOT a matchmaking mode — it is accessed directly via Practice Nets.
GameConfig.MATCH_MODES = {
    RANKED_1V1 = {
        QueueType    = "Ranked",
        TeamSize     = 1,
        TotalPlayers = 2,
        Ranked       = true,
        PartyAllowed = false,   -- No parties in Ranked 1v1
        MaxPartySize = 1,
    },
    TEAM_2V2 = {
        QueueType    = "Team2v2",
        TeamSize     = 2,
        TotalPlayers = 4,
        Ranked       = false,
        PartyAllowed = true,
        MaxPartySize = 2,
    },
    TEAM_3V3 = {
        QueueType    = "Team3v3",
        TeamSize     = 3,
        TotalPlayers = 6,
        Ranked       = false,
        PartyAllowed = true,
        MaxPartySize = 3,
    },
}

-- ─── Matchmaking Configuration ────────────────────────────────────────────────
GameConfig.MATCHMAKING = {
    -- Seconds a player has to Accept before auto-decline (1v1 ranked only)
    MATCH_ACCEPT_TIMEOUT  = 10,
    -- Players required to form a Ranked match
    RANKED_MATCH_SIZE     = 2,
    -- Players required to form a 2v2 match
    TEAM_2V2_MATCH_SIZE   = 4,
    -- Players required to form a 3v3 match
    TEAM_3V3_MATCH_SIZE   = 6,
    -- Seconds between each matchmaking poll on the server
    POLL_INTERVAL         = 3,
    -- Minimum seconds between JoinQueue calls per player (anti-spam)
    QUEUE_SPAM_COOLDOWN   = 4,
    -- Maximum wait time shown in UI (past this shows "4:59+")
    MAX_WAIT_DISPLAY      = 299,
    -- Seconds between QueueStatusUpdate broadcasts to queued players
    STATUS_BROADCAST_INTERVAL = 5,
    -- Maximum allowed time in queue before auto-removal (0 = disabled)
    MAX_QUEUE_TIME        = 0,
    -- Seconds after team match assembled before ready screen closes and match starts
    TEAM_READY_TIMEOUT    = 30,
}

-- ─── Ranked MMR & Rating System ───────────────────────────────────────────────
GameConfig.RANKED = {
    -- Starting MMR for all new players
    DEFAULT_MMR              = 1000,
    -- MMR gained per ranked win
    WIN_MMR_GAIN             = 25,
    -- MMR lost per ranked loss
    LOSS_MMR_LOSS            = 20,
    -- Number of placement matches before permanent rank assignment
    PLACEMENT_MATCH_COUNT    = 5,
    -- Minimum possible MMR (floor)
    MIN_MMR                  = 100,
    -- Maximum possible MMR (no cap currently, but configurable)
    MAX_MMR                  = 9999,
    -- Base MMR tolerance for matching (players within this range can match)
    SEARCH_TOLERANCE_BASE    = 150,
    -- How much tolerance expands per second of wait time
    SEARCH_EXPANSION_PER_SEC = 10,
    -- Maximum MMR expansion from wait time
    MAX_SEARCH_EXPANSION     = 600,
    -- Minimum seconds in queue before expansion begins
    EXPANSION_START_DELAY    = 15,
}

-- ─── Rank Tiers ───────────────────────────────────────────────────────────────
-- Each tier has an MMR threshold (minimum MMR to be in that tier),
-- a display color, an icon, and optional divisions (I, II, III).
-- Tiers are checked in order from highest to lowest.
GameConfig.RANK_TIERS = {
    { Tier = "Champion", MinMMR = 2800, Icon = "👑", Color = Color3.fromRGB(255, 215, 0),   Divisions = 0 },
    { Tier = "Master",   MinMMR = 2200, Icon = "💎", Color = Color3.fromRGB(120, 220, 255), Divisions = 0 },
    { Tier = "Diamond",  MinMMR = 1800, Icon = "🔷", Color = Color3.fromRGB(90, 190, 255),  Divisions = 3 },
    { Tier = "Platinum", MinMMR = 1400, Icon = "🥈", Color = Color3.fromRGB(180, 230, 210), Divisions = 3 },
    { Tier = "Gold",     MinMMR = 1100, Icon = "🥇", Color = Color3.fromRGB(255, 200, 50),  Divisions = 3 },
    { Tier = "Silver",   MinMMR = 800,  Icon = "⚪", Color = Color3.fromRGB(200, 200, 200), Divisions = 3 },
    { Tier = "Bronze",   MinMMR = 0,    Icon = "🟤", Color = Color3.fromRGB(180, 120, 60),  Divisions = 3 },
}

-- ─── Season Configuration ─────────────────────────────────────────────────────
-- Seasons track per-player season MMR, wins, losses, peak rank.
-- Season reset preserves: career stats, cosmetics, achievements, inventory.
-- Season reset resets: SeasonMMR, SeasonWins, SeasonLosses, SeasonPeakRank,
--   SeasonMatches, PlacementComplete.
GameConfig.SEASONS = {
    -- Current season metadata (update SeasonId each new season)
    CURRENT_SEASON_ID    = "S1",
    -- Season duration in days (0 = manual end via admin)
    SEASON_DURATION_DAYS = 90,
    -- MMR soft reset on new season: blend toward DEFAULT_MMR
    SEASON_RESET_BLEND   = 0.25,   -- New season MMR = current * (1-blend) + default * blend
    -- Whether to run placements again each season
    SEASON_PLACEMENTS    = true,
    SEASON_PLACEMENT_COUNT = 5,
}

-- ─── Teleportation & Server Configuration ─────────────────────────────────────────
GameConfig.TELEPORT = {
    STUDIO_SIMULATION_MODE = true,
    SIMULATED_LOAD_TIME    = 4.5,
    MATCH_PLACE_ID         = 0,
    MAX_RETRY_ATTEMPTS     = 3,
}

-- ─── Party System Configuration ──────────────────────────────────────────────────
GameConfig.PARTY = {
    MAX_PARTY_SIZE         = 3,    -- Supports up to 3v3 parties
    MAX_PARTY_SIZE_RANKED  = 1,    -- Ranked 1v1: parties not allowed
    MAX_PARTY_SIZE_2V2     = 2,    -- 2v2: max 2 per party
    MAX_PARTY_SIZE_3V3     = 3,    -- 3v3: max 3 per party
    INVITE_TIMEOUT         = 15,   -- seconds before invite expires
}

-- ─── Private Matches / Room Code Configuration ──────────────────────────────────
GameConfig.PRIVATE_ROOMS = {
    CODE_LENGTH          = 6,    -- e.g. "CRK123"
    ROOM_EXPIRATION      = 600,  -- 10 minutes unused room lifetime
    READY_TIMEOUT        = 60,   -- seconds all players have to ready up
}

-- ─── Team Communication (Quick Chat) ─────────────────────────────────────────
-- Messages teammates can send during a match via the quick-chat panel.
GameConfig.TEAM_COMMUNICATION = {
    { Id = "go_big",     Text = "GO BIG!",      Icon = "💥" },
    { Id = "play_safe",  Text = "PLAY SAFE!",   Icon = "🛡️" },
    { Id = "your_call",  Text = "YOUR CALL!",   Icon = "👋" },
    { Id = "nice",       Text = "NICE!",         Icon = "👏" },
    { Id = "good_one",   Text = "GOOD ONE!",    Icon = "🎯" },
    { Id = "we_got_this",Text = "WE GOT THIS!", Icon = "💪" },
    { Id = "focus",      Text = "FOCUS!",        Icon = "🎯" },
    { Id = "good_luck",  Text = "GOOD LUCK!",   Icon = "🍀" },
}

-- ─── Team MVP Scoring ─────────────────────────────────────────────────────────
-- MVP is calculated server-side after each team match.
-- Weights are configurable here.
GameConfig.MVP_WEIGHTS = {
    RunsScored   = 1.0,   -- 1 point per run scored
    WicketsTaken = 10.0,  -- 10 points per wicket taken
    WinBonus     = 25.0,  -- Bonus points for being on the winning team
}

-- ─── Loading Screen Configuration ────────────────────────────────────────────────
GameConfig.LOADING_SCREEN = {
    MIN_DISPLAY_TIME     = 3.5,
    FADE_TIME            = 0.6,
    TIPS = {
        "Predicting your opponent's number pattern is key to scoring big runs!",
        "In Ranked mode, your MMR determines who you face. Climb the ladder!",
        "Both batter and bowler choose numbers from 1 to 6 simultaneously.",
        "If the batter and bowler match numbers, the batter is OUT!",
        "In 2v2 and 3v3, teammates bat in rotation. Each player matters!",
        "Complete placement matches to earn your permanent rank badge.",
        "Team communication helps coordinate with your teammates mid-match!",
        "Winning Ranked matches earns you MMR and progresses your season rank.",
        "Practice in the nets to sharpen your skills — no MMR is at stake!",
    },
}

-- ─── Interaction System ───────────────────────────────────────────────────────
GameConfig.INTERACTION_RADIUS = 12   -- studs

-- Phase 5: QueueCasual removed. QueueTeam2v2 and QueueTeam3v3 added.
GameConfig.INTERACTABLES = {
    { Tag = "QueueRanked",     Label = "Join Ranked 1v1",       Icon = "🏆" },
    { Tag = "QueueTeam2v2",    Label = "Join Team 2v2",         Icon = "🔥" },
    { Tag = "QueueTeam3v3",    Label = "Join Team 3v3",         Icon = "⚡" },
    { Tag = "PracticeEntrance",Label = "Enter Practice Nets",   Icon = "🎯" },
    { Tag = "ShopEntrance",    Label = "Open Cosmetic Shop",   Icon = "🛒" },
    { Tag = "LuckySpinArea",   Label = "Spin Lucky Wheel",     Icon = "🎰" },
    { Tag = "TournamentGate",  Label = "Tournament  (Coming Soon)",Icon = "🏆" },
    { Tag = "Bench",           Label = "Sit Down",               Icon = "🪑" },
}

-- ─── Visual Theme ─────────────────────────────────────────────────────────────
GameConfig.THEME = {
    Gold       = Color3.fromRGB(255, 215,   0),
    Navy       = Color3.fromRGB( 15,  30,  70),
    Green      = Color3.fromRGB( 52, 170,  85),
    White      = Color3.fromRGB(255, 255, 255),
    Dark       = Color3.fromRGB( 12,  12,  22),
    GlowOrange = Color3.fromRGB(255, 140,  50),
    GlowBlue   = Color3.fromRGB( 80, 160, 255),
    Ranked     = Color3.fromRGB(255, 180,   0),  -- Ranked gold
    Team2v2    = Color3.fromRGB( 52, 180, 255),  -- 2v2 blue
    Team3v3    = Color3.fromRGB(180,  80, 255),  -- 3v3 purple
}

-- ─── Ranked Leaderboard Data ──────────────────────────────────────────────────
-- Placeholder boards until DataStore is populated with real ranked data.
GameConfig.PLACEHOLDER_BOARD_DATA = {
    ["Top MMR"]     = { {"CricketKing",2500}, {"SixMaster",2200}, {"BowlerPro",2000}, {"AceStriker",1850}, {"GoldBatter",1700} },
    ["Top Rank"]    = { {"Champion99", 2900}, {"Legends",  2750}, {"ElitePro", 2600}, {"Grandmaster",2400},{"Immortal", 2250} },
    ["Most Wins"]   = { {"WinFarmer",   500}, {"MatchKing",  420}, {"Veterans",  385}, {"Grinder",   310}, {"Veteran",   275} },
    ["Best Streak"] = { {"UnStoppable",  25}, {"HotStreak",  20}, {"OnFire",     15}, {"Consistent",  12}, {"Clutch",     10} },
}

-- ─── Cricket Match Configuration (Phase 3) ───────────────────────────────────────────
GameConfig.CRICKET = {
    OVERS_PER_INNINGS   = 3,     -- Number of overs per innings (3 overs = 18 balls)
    BALLS_PER_OVER      = 6,     -- Balls per over
    BALL_TIMER_SECONDS  = 10,    -- Seconds each player has to submit a number
    AUTO_SUBMIT_RANDOM  = true,  -- Auto-submit a random number on timer expiry
    MIN_NUMBER          = 1,     -- Minimum selectable hand cricket number
    MAX_NUMBER          = 6,     -- Maximum selectable hand cricket number
    INTRO_DURATION      = 4,     -- Seconds to show the VS player intro screen
    TOSS_FLIP_DURATION  = 3,     -- Seconds the animated coin spins
    TOSS_CHOICE_TIMEOUT = 15,    -- Seconds winner has to pick Bat or Bowl
    INNINGS_BREAK_DURATION = 5,  -- Seconds between innings
    RESULT_DISPLAY_DURATION= 8,  -- Seconds winner screen shows before buttons appear
    RUN_MILESTONES = { 25, 50, 75, 100 },
    LAST_OVER_BALL  = 6,
    LOW_SCORE_DEFENSE_THRESHOLD = 20,
    -- DEV: auto-start a solo test match when only 1 player is in server
    AUTO_SOLO_TEST = false,
    -- Wickets before innings ends (2 = standard hand cricket)
    MAX_WICKETS    = 2,
    -- Team match wickets: each player dismissed = 1 wicket, total = team_size
    -- Last batter is out when ALL_WICKETS wickets fallen
    TEAM_WICKET_PER_PLAYER = 1,  -- each batter has 1 life in team mode
}

-- ─── Match Audio (Phase 3) ───────────────────────────────────────────────────────
GameConfig.MATCH_AUDIO = {
    BatHit       = { Id = "rbxassetid://153092315",   Volume = 0.9 },
    Wicket       = { Id = "",                         Volume = 0.85 },
    CrowdCheer   = { Id = "",                         Volume = 0.6,  Looped = true },
    CrowdGroan   = { Id = "",                         Volume = 0.5 },
    CrowdBigCheer= { Id = "",                         Volume = 0.8 },
    Whistle      = { Id = "rbxassetid://153092315",   Volume = 0.7 },
    CoinFlip     = { Id = "rbxassetid://153092315",   Volume = 0.6 },
    CountdownBeep= { Id = "rbxassetid://153092315",   Volume = 0.5 },
    FinalBeep    = { Id = "rbxassetid://876939830",   Volume = 0.8 },
    Victory      = { Id = "rbxassetid://876939830",   Volume = 1.0 },
    Defeat       = { Id = "",                         Volume = 0.7 },
    MilestoneRun = { Id = "",                         Volume = 0.9 },
    BallThrow    = { Id = "rbxassetid://153092315",   Volume = 0.5 },
    Fireworks    = { Id = "",                         Volume = 0.8 },
    Ambient      = { Id = "",                         Volume = 0.15, Looped = true },
}

-- ─── Animation IDs (Phase 3) ─────────────────────────────────────────────────────
GameConfig.ANIMATION_IDS = {
    Idle          = 0,
    BattingStance = 0,
    BowlingStance = 0,
    BatHit        = 0,
    WicketReaction= 0,
    Celebration   = 0,
    Disappointed  = 0,
    Victory       = 0,
    Defeat        = 0,
    UmpireOut     = 0,
}

-- ─── Match Camera Positions (Phase 3) ──────────────────────────────────────────────
GameConfig.MATCH_CAMERAS = {
    Intro    = { Offset = Vector3.new( 0, 25, 50), LookOffset = Vector3.new(0, 0, 0),  Duration = 3.0 },
    Toss     = { Offset = Vector3.new( 0, 15, 12), LookOffset = Vector3.new(0, 1, 0),  Duration = 1.2 },
    Batting  = { Offset = Vector3.new( 0, 7.5, -28), LookOffset = Vector3.new(0, 4.5, 22), Duration = 0.8 },
    Wicket   = { Offset = Vector3.new( 3, 4,  8),  LookOffset = Vector3.new(0, 2, 0),  Duration = 0.6 },
    InningsBreak = { Offset = Vector3.new(0, 60, 30), LookOffset = Vector3.new(0, 0, 0), Duration = 1.5 },
    Victory  = { Offset = Vector3.new(20, 10, 15), LookOffset = Vector3.new(0, 5, 0),  Duration = 1.0 },
}

-- ─── Commentary Lines (Phase 3) ────────────────────────────────────────────────────
GameConfig.COMMENTARY = {
    Normal = {
        "What a delivery!",
        "Brilliant batting!",
        "Great cricket!",
        "Edge of the seat stuff!",
        "The crowd is loving this!",
        "Textbook technique!",
        "Superb running between the wickets!",
        "This is outstanding hand cricket!",
        "Both players are locked in!",
        "The pressure is building!",
    },
    RunScored = {
        "Runs on the board!",
        "That goes for runs!",
        "Cracking shot!",
        "Beautifully played!",
        "That's timed to perfection!",
        "Dispatched to the boundary!",
    },
    Six = {
        "MAXIMUM! SIX RUNS!",
        "That's a huge six!",
        "Into the stands!",
        "What a clean hit!",
        "SIX! The crowd goes wild!",
    },
    Wicket = {
        "OUT! Brilliant dismissal!",
        "The batter is OUT!",
        "What a delivery! OUT!",
        "Gone! The match numbers matched!",
        "OUT! Superb bowling!",
        "The umpire's finger goes up!",
    },
    LastOver = {
        "Final over! Everything on the line!",
        "Last 6 balls — who will prevail?",
        "It all comes down to this!",
        "The final over has begun!",
    },
    Chase = {
        "The chase is on!",
        "Can they do it?",
        "The target is in sight!",
        "Every run matters now!",
        "The pressure is immense!",
    },
    Close = {
        "So close! Just a few runs needed!",
        "This could go either way!",
        "Nail-biting finish!",
        "What a match this is turning out to be!",
    },
    Milestone = {
        "FIFTY! What a milestone!",
        "Magnificent batting!",
        "The milestones keep coming!",
        "Century on the cards?",
    },
}

-- ─── Phase 4: Progression & Economy Configuration ──────────────────────────────
GameConfig.PROGRESSION = {
    BASE_XP             = 100,
    CURVE_EXPONENT      = 1.15,
    MAX_LEVEL           = 100,

    MATCH_REWARDS = {
        PLAY_MATCH_XP     = 50,
        WIN_MATCH_XP      = 85,
        RUN_SCORED_XP     = 2,
        WICKET_TAKEN_XP   = 15,

        PLAY_MATCH_COINS  = 40,
        WIN_MATCH_COINS   = 85,
        RUN_SCORED_COINS  = 1,
        WICKET_TAKEN_COINS= 10,
    },

    RARITY_CONFIG = {
        Common    = { Color = Color3.fromRGB(180, 180, 180), Hex = "#B4B4B4", Order = 1 },
        Rare      = { Color = Color3.fromRGB( 60, 160, 255), Hex = "#3CA0FF", Order = 2 },
        Epic      = { Color = Color3.fromRGB(170,  60, 255), Hex = "#AA3CFF", Order = 3 },
        Legendary = { Color = Color3.fromRGB(255, 180,  00), Hex = "#FFB400", Order = 4 },
        Mythic    = { Color = Color3.fromRGB(255,  50, 100), Hex = "#FF3264", Order = 5 },
        Limited   = { Color = Color3.fromRGB(  0, 230, 200), Hex = "#00E6C8", Order = 6 },
    },

    DAILY_REWARDS = {
        { Day = 1, Type = "Coins",     Amount = 100, Icon = "🪙", Name = "100 Coins" },
        { Day = 2, Type = "XP",        Amount = 150, Icon = "⭐", Name = "150 XP" },
        { Day = 3, Type = "Coins",     Amount = 250, Icon = "🪙", Name = "250 Coins" },
        { Day = 4, Type = "Cosmetic",  Id = "bat_golden_starter", Icon = "🏏", Name = "Golden Starter Bat" },
        { Day = 5, Type = "Coins",     Amount = 500, Icon = "🪙", Name = "500 Coins" },
        { Day = 6, Type = "XP",        Amount = 400, Icon = "⭐", Name = "400 XP" },
        { Day = 7, Type = "Title",     Id = "title_hand_cricket_legend", Icon = "👑", Name = "Legend Title" },
    },

    ACHIEVEMENTS = {
        { Id = "first_match",    Title = "First Steps",         Description = "Play your first Hand Cricket match.",      RewardCoins = 50,  RewardXP = 50,  Category = "Match" },
        { Id = "first_win",      Title = "First Victory",       Description = "Win your first match.",                    RewardCoins = 100, RewardXP = 100, Category = "Match" },
        { Id = "first_ranked_win",Title = "Ranked Debut",       Description = "Win your first Ranked match.",             RewardCoins = 150, RewardXP = 150, Category = "Ranked" },
        { Id = "runs_100",       Title = "Century Club",        Description = "Score 100 total runs across all matches.", RewardCoins = 200, RewardXP = 200, Category = "Runs" },
        { Id = "runs_500",       Title = "Run Machine",         Description = "Score 500 total runs.",                    RewardCoins = 500, RewardXP = 500, Category = "Runs" },
        { Id = "runs_1000",      Title = "Master Blaster",      Description = "Score 1000 total runs.",                   RewardCoins = 1000,RewardXP = 1000,Category = "Runs" },
        { Id = "matches_50",     Title = "Veteran Player",      Description = "Play 50 matches.",                         RewardCoins = 400, RewardXP = 400, Category = "Match" },
        { Id = "matches_100",    Title = "Cricket Fanatic",     Description = "Play 100 matches.",                        RewardCoins = 800, RewardXP = 800, Category = "Match" },
        { Id = "win_streak_10",  Title = "Unstoppable",         Description = "Achieve a 10-match win streak.",           RewardCoins = 1200,RewardXP = 1200,Category = "Streak" },
        { Id = "highest_score",  Title = "Big Hitter",          Description = "Score 30+ runs in a single match.",        RewardCoins = 300, RewardXP = 300, Category = "Runs" },
        { Id = "perfect_chase",  Title = "Master Chaser",       Description = "Win chasing without losing a wicket.",     RewardCoins = 500, RewardXP = 500, Category = "Match" },
        { Id = "clutch_victory", Title = "Clutch Finisher",     Description = "Win a match on the very last ball.",       RewardCoins = 600, RewardXP = 600, Category = "Match" },
        { Id = "reach_gold",     Title = "Going for Gold",      Description = "Reach Gold rank in Ranked mode.",          RewardCoins = 500, RewardXP = 500, Category = "Ranked" },
        { Id = "reach_diamond",  Title = "Diamond Standard",    Description = "Reach Diamond rank in Ranked mode.",       RewardCoins = 1000,RewardXP = 1000,Category = "Ranked" },
        { Id = "team_mvp",       Title = "Team MVP",            Description = "Earn MVP in a team match.",                RewardCoins = 200, RewardXP = 200, Category = "Team" },
        { Id = "team_win_10",    Title = "Team Player",         Description = "Win 10 team matches (2v2 or 3v3).",        RewardCoins = 400, RewardXP = 400, Category = "Team" },
    },

    MISSIONS = {
        Daily = {
            { Id = "d_play_3",    Title = "Match Enthusiast",   Description = "Play 3 matches",         Target = 3,  Metric = "MatchesPlayed", RewardCoins = 100, RewardXP = 100 },
            { Id = "d_score_75",  Title = "Run Collector",      Description = "Score 75 runs",          Target = 75, Metric = "RunsScored",    RewardCoins = 150, RewardXP = 150 },
            { Id = "d_wickets_5", Title = "Bowler's Triumph",   Description = "Take 5 wickets",         Target = 5,  Metric = "WicketsTaken",  RewardCoins = 150, RewardXP = 150 },
            { Id = "d_win_2",     Title = "Double Victory",     Description = "Win 2 matches",          Target = 2,  Metric = "MatchesWon",    RewardCoins = 200, RewardXP = 200 },
            { Id = "d_ranked_1",  Title = "Ranked Warrior",     Description = "Play 1 Ranked match",    Target = 1,  Metric = "RankedPlayed",  RewardCoins = 120, RewardXP = 120 },
            { Id = "d_team_1",    Title = "Team Player",        Description = "Play 1 team match",      Target = 1,  Metric = "TeamPlayed",    RewardCoins = 120, RewardXP = 120 },
        },
        Weekly = {
            { Id = "w_win_25",     Title = "Weekly Champion",   Description = "Win 25 matches",         Target = 25, Metric = "MatchesWon",    RewardCoins = 1000, RewardXP = 1000 },
            { Id = "w_score_500",  Title = "Heavy Scorer",      Description = "Score 500 runs",         Target = 500,Metric = "RunsScored",    RewardCoins = 1200, RewardXP = 1200 },
            { Id = "w_wickets_50", Title = "Wicket Master",     Description = "Take 50 wickets",        Target = 50, Metric = "WicketsTaken",  RewardCoins = 1200, RewardXP = 1200 },
            { Id = "w_ranked_10",  Title = "Ranked Grinder",    Description = "Play 10 Ranked matches", Target = 10, Metric = "RankedPlayed",  RewardCoins = 800,  RewardXP = 800 },
        },
    },

    SHOP_ITEMS = {
        -- Bats
        { Id = "bat_classic_willow", Name = "Classic Willow",   Category = "CricketBat", Rarity = "Common",    Price = 150,  Description = "Traditional English willow bat.",       Icon = "🏏" },
        { Id = "bat_golden_starter", Name = "Golden Willow",    Category = "CricketBat", Rarity = "Rare",      Price = 300,  Description = "A sleek willow bat with golden trims.", Icon = "🏏" },
        { Id = "bat_neon_blaster",   Name = "Neon Impulse",     Category = "CricketBat", Rarity = "Epic",      Price = 850,  Description = "Futuristic neon glowing bat.",           Icon = "⚡" },
        { Id = "bat_fire_striker",   Name = "Flame Striker",    Category = "CricketBat", Rarity = "Legendary", Price = 2500, Description = "Forged in extreme heat.",                Icon = "🔥" },
        { Id = "bat_cyber_katana",   Name = "Cyber Katana",     Category = "CricketBat", Rarity = "Mythic",    Price = 6000, Description = "Laser-edged high frequency cricket bat.", Icon = "🗡️" },

        -- Ball Skins
        { Id = "ball_red_classic",   Name = "Classic Leather",  Category = "BallSkin",   Rarity = "Common",    Price = 100,  Description = "Traditional red leather match ball.",    Icon = "🔴" },
        { Id = "ball_white_leather", Name = "Pro White Leather",Category = "BallSkin",   Rarity = "Rare",      Price = 350,  Description = "Pristine white ball for night matches.", Icon = "⚪" },
        { Id = "ball_golden_globe",  Name = "Golden Sphere",    Category = "BallSkin",   Rarity = "Epic",      Price = 1000, Description = "Pure gold mirror finish.",              Icon = "🟡" },
        { Id = "ball_fireball",      Name = "Inferno Ball",     Category = "BallSkin",   Rarity = "Legendary", Price = 3000, Description = "Leaves a fiery particle trail.",         Icon = "🔥" },
        { Id = "ball_cosmic_nebula", Name = "Nebula Sphere",    Category = "BallSkin",   Rarity = "Mythic",    Price = 5500, Description = "Glows with the energy of deep space.",  Icon = "🌌" },

        -- Celebrations & Victory Effects
        { Id = "celeb_backflip",     Name = "Victory Backflip", Category = "Celebration", Rarity = "Epic",     Price = 1200, Description = "Show off with an acrobatic flip.",     Icon = "🤸" },
        { Id = "celeb_fireworks",    Name = "Grand Fireworks",  Category = "Celebration", Rarity = "Legendary",Price = 3500, Description = "Triggers a massive fireworks display.",  Icon = "🎆" },
        { Id = "celeb_thunder_strike",Name = "Thunder Strike",  Category = "Celebration", Rarity = "Mythic",   Price = 6500, Description = "Call down lightning on match point!",   Icon = "⚡" },

        -- Emotes
        { Id = "emote_wave",         Name = "Friendly Wave",    Category = "Emote",      Rarity = "Common",    Price = 75,   Description = "Wave to your rival.",                   Icon = "👋" },
        { Id = "emote_bat_tap",      Name = "Ready Tap",        Category = "Emote",      Rarity = "Rare",      Price = 250,  Description = "Tap your bat in anticipation.",          Icon = "🏏" },
        { Id = "emote_finger_spin",  Name = "Spin Master",      Category = "Emote",      Rarity = "Epic",      Price = 900,  Description = "Spin the ball deftly on your fingertip.",Icon = "🌀" },
        { Id = "emote_victory_bow",  Name = "Gentleman's Bow",  Category = "Emote",      Rarity = "Legendary", Price = 2200, Description = "Take a humble bow after a century.",    Icon = "🙇" },

        -- Titles
        { Id = "title_rookie",              Name = "Rookie Striker",       Category = "Title", Rarity = "Common",   Price = 50,   Description = "Every legend starts somewhere.", Icon = "🏷️" },
        { Id = "title_century_master",      Name = "Century Master",       Category = "Title", Rarity = "Rare",     Price = 600,  Description = "Known for scoring triple digits.", Icon = "💯" },
        { Id = "title_spin_wizard",         Name = "Spin Wizard",          Category = "Title", Rarity = "Epic",     Price = 1400, Description = "Baffles batters with wicked spin.", Icon = "🧙" },
        { Id = "title_hand_cricket_legend", Name = "Hand Cricket Legend",  Category = "Title", Rarity = "Mythic",   Price = 5000, Description = "The ultimate mark of honor.",     Icon = "👑" },

        -- Nameplates & Frames
        { Id = "plate_gold_frame",   Name = "Gold Border",      Category = "Nameplate",  Rarity = "Rare",      Price = 500,  Description = "Golden frame for your profile.",        Icon = "🖼️" },
        { Id = "plate_neon_cyber",   Name = "Cyberpunk Frame",  Category = "Nameplate",  Rarity = "Epic",      Price = 1500, Description = "Animated cyber neon outline.",         Icon = "🌐" },
        { Id = "plate_royal_amethyst",Name = "Royal Amethyst",  Category = "Nameplate",  Rarity = "Legendary", Price = 3200, Description = "Gleaming purple gemstone border.",      Icon = "💎" },
        { Id = "plate_neon_hexagon", Name = "Hex Shield",       Category = "Nameplate",  Rarity = "Epic",      Price = 1800, Description = "Futuristic honeycomb plate.",           Icon = "🛡️" },

        -- Lobby Effects
        { Id = "effect_sparkle_aura",Name = "Stardust Aura",    Category = "LobbyEffect",Rarity = "Rare",      Price = 800,  Description = "Glittering golden sparkles around you.", Icon = "✨" },
        { Id = "effect_fire_trail",  Name = "Blazing Steps",    Category = "LobbyEffect",Rarity = "Legendary", Price = 4000, Description = "Leave embers wherever you run.",        Icon = "🔥" },
        { Id = "effect_golden_dust", Name = "Midas Footsteps",  Category = "LobbyEffect",Rarity = "Mythic",    Price = 7500, Description = "Pure gold dust swirls at your feet.",   Icon = "🪙" },
    },

    -- ─── Lucky Spin Configuration ───────────────────────────────────────────────
    LUCKY_SPIN = {
        COOLDOWN_SECONDS      = 86400, -- 24 hours between free daily spins
        DUPLICATE_COIN_VALUE  = 250,   -- Coins awarded if a rolled cosmetic is already owned
        SLOTS = {
            { Index = 1, Type = "Coins",     Amount = 150,  Name = "150 Coins",      Icon = "🪙", Rarity = "Common",    Weight = 28, Color = Color3.fromRGB(255, 215, 0) },
            { Index = 2, Type = "XP",        Amount = 200,  Name = "200 XP",         Icon = "⭐", Rarity = "Common",    Weight = 25, Color = Color3.fromRGB(60, 160, 255) },
            { Index = 3, Type = "Coins",     Amount = 400,  Name = "400 Coins",      Icon = "🪙", Rarity = "Rare",      Weight = 18, Color = Color3.fromRGB(255, 180, 0) },
            { Index = 4, Type = "Cosmetic",  Id = "bat_golden_starter", Name = "Golden Willow", Icon = "🏏", Rarity = "Rare", Weight = 10, Color = Color3.fromRGB(255, 140, 0) },
            { Index = 5, Type = "Emote",     Id = "emote_finger_spin",  Name = "Spin Master",  Icon = "🌀", Rarity = "Epic", Weight = 8,  Color = Color3.fromRGB(170, 60, 255) },
            { Index = 6, Type = "XP",        Amount = 500,  Name = "500 XP",         Icon = "⭐", Rarity = "Epic",      Weight = 6,  Color = Color3.fromRGB(100, 80, 255) },
            { Index = 7, Type = "Title",     Id = "title_spin_wizard",  Name = "Spin Wizard",  Icon = "🧙", Rarity = "Epic", Weight = 4,  Color = Color3.fromRGB(255, 50, 100) },
            { Index = 8, Type = "Coins",     Amount = 1200, Name = "JACKPOT! 1.2K 🪙",Icon = "🎰", Rarity = "Legendary", Weight = 1, Color = Color3.fromRGB(255, 225, 50) },
        },
    },
}

-- ─── Phase 6: Monetization Configuration ─────────────────────────────────────
-- All ProductId / PassId values are 0 (stubs).
-- Create products in the Roblox Creator Dashboard and replace 0s before going live.
-- CRITICAL: Nothing here grants a gameplay advantage. Cosmetics only.
GameConfig.MONETIZATION = {

    -- ── Developer Products ─────────────────────────────────────────────────────
    -- Coin Bundles: one-time purchasable, repeatable (processed per receipt).
    COIN_BUNDLES = {
        { ProductId = 0, Name = "Starter Pack",    Coins = 1500,  Label = "1,500 🪙",  RobuxLabel = "R$75"  },
        { ProductId = 0, Name = "Player Pack",     Coins = 4500,  Label = "4,500 🪙",  RobuxLabel = "R$200" },
        { ProductId = 0, Name = "Champion Pack",   Coins = 12000, Label = "12,000 🪙", RobuxLabel = "R$499" },
        { ProductId = 0, Name = "Legend Bundle",   Coins = 30000, Label = "30,000 🪙", RobuxLabel = "R$999" },
    },

    -- Robux Cosmetics: each tied to a unique Developer Product.
    -- Purchasing grants the item (idempotent — re-purchase returns PurchaseGranted but grants nothing).
    ROBUX_COSMETICS = {
        {
            ProductId   = 0,
            ItemId      = "bat_diamond_elite",
            Name        = "Diamond Elite Bat",
            Category    = "CricketBat",
            Rarity      = "Mythic",
            Description = "Forged from raw diamond — the bat of legends.",
            Icon        = "💠",
        },
        {
            ProductId   = 0,
            ItemId      = "bat_cosmic_legend",
            Name        = "Cosmic Legend Bat",
            Category    = "CricketBat",
            Rarity      = "Limited",
            Description = "Infused with the light of a dying star.",
            Icon        = "🌌",
        },
        {
            ProductId   = 0,
            ItemId      = "ball_neon_prism",
            Name        = "Neon Prism Ball",
            Category    = "BallSkin",
            Rarity      = "Mythic",
            Description = "Refracts light into a trail of colours.",
            Icon        = "🔮",
        },
        {
            ProductId   = 0,
            ItemId      = "celeb_confetti_blast",
            Name        = "Confetti Blast",
            Category    = "Celebration",
            Rarity      = "Limited",
            Description = "Celebrate victories with an explosion of confetti.",
            Icon        = "🎉",
        },
        {
            ProductId   = 0,
            ItemId      = "plate_vip_crown",
            Name        = "VIP Crown Frame",
            Category    = "Nameplate",
            Rarity      = "Limited",
            Description = "The royal frame reserved for Arena VIPs.",
            Icon        = "👑",
        },
        {
            ProductId   = 0,
            ItemId      = "title_arena_vip",
            Name        = "Arena VIP",
            Category    = "Title",
            Rarity      = "Limited",
            Description = "A title worn only by the arena's most dedicated fans.",
            Icon        = "🌟",
        },
        {
            ProductId   = 0,
            ItemId      = "theme_cosmic_stadium",
            Name        = "Cosmic Stadium Theme",
            Category    = "StadiumTheme",
            Rarity      = "Mythic",
            Description = "Transform your home ground into an interstellar arena.",
            Icon        = "🌠",
        },
    },

    -- ── Premium Bundles ───────────────────────────────────────────────────────
    -- Packaged offers containing multiple exclusive items at a value discount.
    BUNDLES = {
        {
            ProductId   = 0,
            BundleId    = "bundle_champion",
            Name        = "Champion Grand Bundle",
            RobuxLabel  = "R$799",
            ValueLabel  = "R$1,400 Value",
            Icon        = "🏆",
            Description = "The ultimate package for aspiring Hand Cricket champions.",
            Items = {
                { ItemId = "bat_diamond_elite",     Name = "Diamond Elite Bat",    Icon = "💠", Category = "CricketBat" },
                { ItemId = "ball_neon_prism",       Name = "Neon Prism Ball",      Icon = "🔮", Category = "BallSkin" },
                { ItemId = "title_arena_vip",       Name = "Arena VIP Title",      Icon = "🌟", Category = "Title" },
                { ItemId = "plate_vip_crown",       Name = "VIP Crown Frame",      Icon = "👑", Category = "Nameplate" },
                { ItemId = "celeb_confetti_blast",  Name = "Confetti Blast",       Icon = "🎉", Category = "Celebration" },
            },
        },
        {
            ProductId   = 0,
            BundleId    = "bundle_starter_power",
            Name        = "Starter Power Pack",
            RobuxLabel  = "R$149",
            ValueLabel  = "R$350 Value",
            Icon        = "⚡",
            Description = "Kickstart your arena journey with coins and rare equipment.",
            Coins       = 2500,
            Items = {
                { ItemId = "bat_golden_starter", Name = "Golden Willow",   Icon = "🏏", Category = "CricketBat" },
                { ItemId = "ball_white_leather", Name = "Pro White Ball",  Icon = "⚪", Category = "BallSkin" },
                { ItemId = "plate_gold_frame",   Name = "Gold Border",     Icon = "🖼️", Category = "Nameplate" },
            },
        },
        {
            ProductId   = 0,
            BundleId    = "bundle_all_star_fx",
            Name        = "All-Star FX Bundle",
            RobuxLabel  = "R$499",
            ValueLabel  = "R$900 Value",
            Icon        = "✨",
            Description = "Electrify the lobby and the pitch with custom visual effects.",
            Items = {
                { ItemId = "celeb_thunder_strike", Name = "Thunder Strike",  Icon = "⚡", Category = "Celebration" },
                { ItemId = "effect_fire_trail",    Name = "Blazing Steps",   Icon = "🔥", Category = "LobbyEffect" },
                { ItemId = "effect_sparkle_aura",  Name = "Stardust Aura",   Icon = "✨", Category = "LobbyEffect" },
            },
        },
    },

    -- ── Gamepasses ────────────────────────────────────────────────────────────
    -- Permanent ownership checked via UserOwnsGamePassAsync on every join.
    GAMEPASSES = {
        {
            PassId  = 0,
            Name    = "VIP Arena Pass",
            Perk    = "VIP",
            Label   = "Exclusive VIP title, nameplate badge & lobby VIP tag.",
            Icon    = "👑",
        },
        {
            PassId  = 0,
            Name    = "Coin Booster",
            Perk    = "CoinBoost",
            Label   = "Earn 1.5× coins from every match you play.",
            Icon    = "🪙",
        },
        {
            PassId  = 0,
            Name    = "XP Booster",
            Perk    = "XPBoost",
            Label   = "Earn 1.5× XP from every match you play.",
            Icon    = "⭐",
        },
    },

    -- ── VIP Perks (cosmetic-only — zero gameplay advantage) ───────────────────
    VIP_PERKS = {
        ExclusiveTitleId     = "title_arena_vip",   -- Auto-granted to OwnedCosmetics on VIP detect
        ExclusiveNameplateId = "plate_vip_crown",   -- Auto-granted to OwnedCosmetics on VIP detect
        LobbyBadgeVisible    = true,                -- Show [VIP] tag in lobby name display
        VIPTagLabel          = "[VIP] ",
    },

    -- ── Boost Multipliers ─────────────────────────────────────────────────────
    -- Applied in RewardManager to EARNED match rewards only. No free coins granted.
    COIN_BOOST_MULTIPLIER = 1.5,
    XP_BOOST_MULTIPLIER   = 1.5,

    -- ── Battle Pass (Future-Ready Stub) ───────────────────────────────────────
    -- Set Enabled = true and populate Rewards when Battle Pass launches.
    BATTLE_PASS = {
        Enabled         = false,
        CurrentSeasonId = "BP_S1",
        PassId          = 0,        -- Gamepass ID when live
        FreeRewards     = {},       -- { Tier=number, Type="Coins"|"XP"|"Cosmetic", ... }
        PremiumRewards  = {},       -- Same structure as FreeRewards
    },

    -- ── Receipt Idempotency ───────────────────────────────────────────────────
    -- DataStore key prefix for persisting processed receipt IDs.
    RECEIPT_DATASTORE_NAME = "ProcessedReceipts_v1",
    RECEIPT_DATASTORE_KEY  = "PR_",  -- Prefix + userId, e.g. "PR_123456"
}

return GameConfig
]====]
        results['GameConfig'] = 'OK'
    else
        results['GameConfig'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.ReplicatedStorage.Shared.Constants.Enums end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.ReplicatedStorage.Shared.Constants end)
        if parentOk and parent then
            target = Instance.new('ModuleScript')
            target.Name = 'Enums'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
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
        results['Enums'] = 'OK'
    else
        results['Enums'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.ServerScriptService.Builders.LuckySpinAreaBuilder end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.ServerScriptService.Builders end)
        if parentOk and parent then
            target = Instance.new('ModuleScript')
            target.Name = 'LuckySpinAreaBuilder'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    LuckySpinAreaBuilder.lua
    ══════════════════════════════════════════════════════════════════
    Builds the Lucky Spin Area (east-south of lobby):
      • Circular raised platform
      • Large spin wheel (12 coloured segments)
      • Spinning wheel animation (server heartbeat)
      • Arrow pointer above wheel
      • 4 decorative pillars with light rings
      • "LUCKY SPIN" sign
      • CollectionService tag "LuckySpinArea" on the wheel

    No reward logic — environment only.

    Location in Studio: ServerScriptService > Builders > LuckySpinAreaBuilder
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local CollectionService = game:GetService("CollectionService")
local RunService        = game:GetService("RunService")

local LuckySpinAreaBuilder = {}

local function part(parent,name,size,cf,color,material,transparency)
    local p=Instance.new("Part");p.Name=name;p.Size=size
    p.CFrame=type(cf)=="userdata" and cf or CFrame.new(cf)
    p.Anchored=true;p.CanCollide=true
    p.Color=color or Color3.fromRGB(200,200,200)
    p.Material=material or Enum.Material.SmoothPlastic
    p.Transparency=transparency or 0;p.Parent=parent;return p
end

local function cylinder(parent,name,size,cf,color,material)
    local p=part(parent,name,size,cf,color,material)
    Instance.new("CylinderMesh").Parent=p;return p
end

local function sphere(parent,name,size,cf,color,material)
    local p=part(parent,name,size,cf,color,material)
    local m=Instance.new("SpecialMesh");m.MeshType=Enum.MeshType.Sphere;m.Parent=p;return p
end

local function addLight(p,b,r,c)
    local l=Instance.new("PointLight");l.Brightness=(b or 2)*0.4;l.Range=r;l.Color=c;l.Parent=p  -- scale down
end

function LuckySpinAreaBuilder.build(lobbyFolder: Folder, config: { [string]: any })
    local spinFolder=Instance.new("Folder")
    spinFolder.Name="LuckySpinArea";spinFolder.Parent=lobbyFolder

    local CX=config.LUCKY_SPIN_CENTER.X
    local CZ=config.LUCKY_SPIN_CENTER.Z

    -- ── Ground Platform ───────────────────────────────────────────────────────
    cylinder(spinFolder,"SpinPlatform",Vector3.new(36,1.2,36),
        CFrame.new(CX,0.6,CZ),
        Color3.fromRGB(30,25,60),Enum.Material.SmoothPlastic)
    -- Neon ring
    cylinder(spinFolder,"SpinPlatformRing",Vector3.new(38,0.4,38),
        CFrame.new(CX,1.25,CZ),
        Color3.fromRGB(180,60,255),Enum.Material.Neon,0.2)

    -- ── Wheel Backing (horizontal turntable) ──────────────────────────────────
    local WHEEL_Y = 1.8
    local wheelBacking = cylinder(spinFolder, "WheelBacking",
        Vector3.new(20, 0.8, 20),
        CFrame.new(CX, WHEEL_Y, CZ),
        Color3.fromRGB(20, 15, 40), Enum.Material.SmoothPlastic)

    -- ── Wheel Segments (12 wedge-like parts, arranged horizontally on X-Z plane) ───────────
    local SEGMENT_COLORS = {
        Color3.fromRGB(230,50,50),  Color3.fromRGB(255,140,0),
        Color3.fromRGB(255,215,0),  Color3.fromRGB(80,200,80),
        Color3.fromRGB(0,180,220),  Color3.fromRGB(100,80,255),
        Color3.fromRGB(230,50,50),  Color3.fromRGB(255,140,0),
        Color3.fromRGB(255,215,0),  Color3.fromRGB(80,200,80),
        Color3.fromRGB(0,180,220),  Color3.fromRGB(100,80,255),
    }

    local SEGMENT_COUNT = 12
    local wheelParts = {}

    for i = 1, SEGMENT_COUNT do
        local angle     = (i-1) / SEGMENT_COUNT * math.pi * 2
        local segCF     = CFrame.new(CX, WHEEL_Y + 0.45, CZ)
                          * CFrame.Angles(0, angle, 0)
                          * CFrame.new(0, 0, 5.5)
        local seg       = part(spinFolder, "WheelSeg"..i,
            Vector3.new(3.2, 0.3, 7.5),
            segCF,
            SEGMENT_COLORS[i],
            Enum.Material.Neon,
            0.1)
        wheelParts[i] = seg

        -- Reward text labels on top of segments
        local sg = Instance.new("SurfaceGui")
        sg.Face = Enum.NormalId.Top
        sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        sg.PixelsPerStud = 50
        sg.Parent = seg

        local fr = Instance.new("Frame", sg)
        fr.Size = UDim2.new(1, 0, 1, 0)
        fr.BackgroundTransparency = 1

        local tl = Instance.new("TextLabel", fr)
        tl.Size = UDim2.new(1, 0, 1, 0)
        tl.BackgroundTransparency = 1
        tl.Text = (i % 3 == 0) and "🎁 ITEM" or (i % 2 == 0) and "🪙 COINS" or "✨ XP"
        tl.TextColor3 = Color3.fromRGB(255, 255, 255)
        tl.Font = Enum.Font.GothamBold
        tl.TextScaled = true
    end

    -- Wheel centre hub (raised cylinder at center)
    local hub = cylinder(spinFolder, "WheelHub", Vector3.new(4, 1.4, 4),
        CFrame.new(CX, WHEEL_Y + 0.9, CZ),
        Color3.fromRGB(255, 215, 0), Enum.Material.Neon)
    addLight(hub, 4, 22, Color3.fromRGB(255, 215, 0))

    -- Tag the hub as interactable
    CollectionService:AddTag(hub, "LuckySpinArea")

    -- ── Spin Animation (horizontal turntable rotation across X/Z axes) ────────────
    local wheelModel = Instance.new("Model")
    wheelModel.Name  = "SpinWheel"
    wheelModel.Parent = spinFolder

    wheelBacking.Parent = wheelModel
    hub.Parent          = wheelModel
    for _, seg in ipairs(wheelParts) do seg.Parent = wheelModel end

    -- PrimaryPart at centre (horizontal orientation)
    local wheelRoot = cylinder(wheelModel, "WheelRoot", Vector3.new(0.1, 0.1, 0.1),
        CFrame.new(CX, WHEEL_Y + 0.45, CZ),
        Color3.fromRGB(0, 0, 0), Enum.Material.SmoothPlastic)
    wheelRoot.Transparency = 1
    wheelRoot.CanCollide   = false
    wheelModel.PrimaryPart = wheelRoot

    local SLOW_SPEED = 20   -- degrees/second (horizontal rotation)
    RunService.Heartbeat:Connect(function(dt)
        if wheelModel and wheelModel.Parent and wheelRoot and wheelRoot.Parent then
            local newCF = wheelRoot.CFrame * CFrame.Angles(0, math.rad(SLOW_SPEED * dt), 0)
            wheelModel:SetPrimaryPartCFrame(newCF)
        end
    end)

    -- ── Arrow Pointer (pointing horizontally at the wheel) ────────────────────────
    local arrow = part(spinFolder, "SpinArrow", Vector3.new(1.2, 0.5, 3.5),
        CFrame.new(CX, WHEEL_Y + 1.2, CZ + 10.5) * CFrame.Angles(0, math.pi, 0),
        Color3.fromRGB(255, 215, 0), Enum.Material.Neon)
    local arrowTip = part(spinFolder, "SpinArrowTip", Vector3.new(2.2, 0.5, 1.8),
        CFrame.new(CX, WHEEL_Y + 1.2, CZ + 8.8) * CFrame.Angles(0, math.pi, 0),
        Color3.fromRGB(255, 60, 60), Enum.Material.Neon)
    addLight(arrow, 2, 12, Color3.fromRGB(255, 215, 0))

    -- ── Decorative Pillars ────────────────────────────────────────────────────
    for i=1,4 do
        local a=(i-1)/4*math.pi*2
        local ppos=Vector3.new(CX+math.cos(a)*16,0,CZ+math.sin(a)*16)
        cylinder(spinFolder,"SpinPillar"..i,Vector3.new(0.8,14,0.8),
            CFrame.new(ppos+Vector3.new(0,7,0)),
            Color3.fromRGB(80,60,120),Enum.Material.SmoothPlastic)
        -- Light ring at top
        local top=sphere(spinFolder,"SpinPillarTop"..i,Vector3.new(2,2,2),
            CFrame.new(ppos+Vector3.new(0,14.8,0)),
            SEGMENT_COLORS[i*3],Enum.Material.Neon)
        addLight(top,3,18,SEGMENT_COLORS[i*3])
    end

    -- ── Sign ──────────────────────────────────────────────────────────────────
    local sign=part(spinFolder,"LuckySpinSign",Vector3.new(18,4,0.5),
        CFrame.new(CX,14,CZ-14),
        Color3.fromRGB(20,10,50),Enum.Material.SmoothPlastic)
    addLight(sign,2,20,Color3.fromRGB(180,60,255))
    CollectionService:AddTag(sign,"LuckySpinArea")
    local sg=Instance.new("SurfaceGui");sg.Face=Enum.NormalId.Front
    sg.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;sg.PixelsPerStud=50;sg.Parent=sign
    local fr=Instance.new("Frame",sg);fr.Size=UDim2.new(1,0,1,0);fr.BackgroundTransparency=1
    local tl=Instance.new("TextLabel",fr);tl.Size=UDim2.new(1,0,1,0)
    tl.BackgroundTransparency=1;tl.Text="🎰  LUCKY SPIN"
    tl.TextColor3=Color3.fromRGB(255,215,0);tl.Font=Enum.Font.GothamBold;tl.TextScaled=true

    print("[LuckySpinAreaBuilder] Built.")
end

return LuckySpinAreaBuilder
]====]
        results['LuckySpinAreaBuilder'] = 'OK'
    else
        results['LuckySpinAreaBuilder'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.ServerScriptService.Managers.ProfileManager end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.ServerScriptService.Managers end)
        if parentOk and parent then
            target = Instance.new('Script')
            target.Name = 'ProfileManager'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    ProfileManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4 + Phase 5: Master player profile orchestrator.

    RESPONSIBILITIES:
      • Maintains in-memory profile session cache (_cache[userId])
      • Generates default template for new players
      • Integrates with DataManager for load/save
      • Auto-saves cached profiles every 5 minutes & on server shutdown
      • Fires RemoteEvent ProfileUpdated to sync state to client

    Location in Studio: ServerScriptService > Managers > ProfileManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local GameConfig  = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local TableUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("TableUtil"))

local ProfileManager = {}

local _cache: { [number]: table } = {} -- userId -> profile table
local _autoSaveThread: thread? = nil

-- ─── Default Profile Factory ──────────────────────────────────────────────────

local function createDefaultProfile(player: Player): table
    return {
        DataVersion            = 1,
        UserId                 = player.UserId,
        DisplayName            = player.DisplayName,
        Username               = player.Name,
        Level                  = 1,
        Experience             = 0,
        Coins                  = 150, -- Starting bonus
        TotalMatches           = 0,
        Wins                   = 0,
        Losses                 = 0,
        Draws                  = 0,
        WinRate                = 0,
        HighestScore           = 0,
        HighestChase           = 0,
        BestDefense            = 0,
        LongestWinStreak       = 0,
        CurrentWinStreak       = 0,
        TotalRuns              = 0,
        TotalWickets           = 0,
        TotalBallsPlayed       = 0,
        Achievements           = {},
        DailyReward            = { LastClaimTimestamp = 0, CurrentStreak = 0, ClaimedToday = false },
        DailyMissions          = {},
        WeeklyMissions         = {},
        LastMissionResetDay    = 0,
        LastMissionResetWeek   = 0,
        OwnedCosmetics         = {
            ["bat_golden_starter"] = true,
            ["ball_red_classic"]   = true,
            ["title_rookie"]       = true,
        },
        EquippedCosmetics      = {
            ["CricketBat"] = "bat_golden_starter",
            ["BallSkin"]   = "ball_red_classic",
            ["Title"]      = "title_rookie",
        },
        OwnedTitles            = { ["title_rookie"] = true },
        EquippedTitle          = "title_rookie",
        OwnedNameplates        = {},
        EquippedNameplate      = "",
        FavoriteCosmetics      = {},
        ExpansionData          = {},

        -- ── Phase 5: Ranked & Season ─────────────────────────────────────────────
        RankedData = {
            MMR                    = 1000,
            RankTier               = "Bronze",
            Division               = 3,
            PlacementMatchesPlayed = 0,
            PlacementWins          = 0,
            PlacementLosses        = 0,
            PlacementComplete      = false,
            RankedWins             = 0,
            RankedLosses           = 0,
            CurrentWinStreak       = 0,
            LongestRankedWinStreak = 0,
            PeakMMR                = 1000,
            PeakRank               = "Bronze",
        },
        SeasonData = {
            SeasonId           = "",   -- populated by SeasonManager on first match
            SeasonMMR          = 1000,
            SeasonWins         = 0,
            SeasonLosses       = 0,
            SeasonPeakRank     = "Bronze",
            SeasonMatches      = 0,
            PlacementComplete  = false,
        },
        TeamStats = {
            Team2v2Wins   = 0,
            Team2v2Losses = 0,
            Team3v3Wins   = 0,
            Team3v3Losses = 0,
            TeamMVPCount  = 0,
        },

        -- ── Phase 6: Monetization ─────────────────────────────────────────────
        MonetizationData = {
            IsVIP              = false,  -- VIP Arena Pass owner
            HasCoinBoost       = false,  -- Coin Booster gamepass owner
            HasXPBoost         = false,  -- XP Booster gamepass owner
            TotalRobuxSpent    = 0,      -- Informational total; never used for gameplay gating
            ProcessedReceipts  = {},     -- Session-level idempotency: purchaseId (string) → true
        },

        -- ── Phase 6: Lucky Spin & Cooldown ────────────────────────────────────
        SpinData = {
            LastFreeSpinTimestamp = 0,
            TotalSpins            = 0,
            SpinTokens            = 0,
        },
    }
end

-- ─── Data Reconciliation ──────────────────────────────────────────────────────
-- Ensures missing fields in legacy profiles are filled with default values.
local function reconcileProfile(data: table, default: table): table
    for k, v in pairs(default) do
        if data[k] == nil then
            data[k] = type(v) == "table" and TableUtil.deepCopy(v) or v
        end
    end
    return data
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function ProfileManager.loadProfile(player: Player): table
    local userId = player.UserId
    local default = createDefaultProfile(player)

    local dataMgr = _G.DataManager
    if dataMgr then
        local ok, loadedData = dataMgr.loadData(userId)
        if ok and loadedData then
            _cache[userId] = reconcileProfile(loadedData, default)
        else
            _cache[userId] = default
        end
    else
        _cache[userId] = default
    end

    -- Update username / display name in profile
    _cache[userId].DisplayName = player.DisplayName
    _cache[userId].Username    = player.Name

    print(("[ProfileManager] Profile active for %s (%d) | Level: %d | Coins: %d"):format(
        player.Name, userId, _cache[userId].Level, _cache[userId].Coins))

    ProfileManager.pushProfileToClient(player)
    return _cache[userId]
end

function ProfileManager.saveProfile(player: Player): boolean
    local userId = player.UserId
    local profile = _cache[userId]
    if not profile then return false end

    local dataMgr = _G.DataManager
    if dataMgr then
        return dataMgr.saveData(userId, profile)
    end
    return true
end

function ProfileManager.unloadProfile(player: Player)
    local userId = player.UserId
    if _cache[userId] then
        ProfileManager.saveProfile(player)
        _cache[userId] = nil
        print(("[ProfileManager] Unloaded profile for %s (%d)"):format(player.Name, userId))
    end
end

function ProfileManager.getProfile(player: Player): table?
    return _cache[player.UserId]
end

function ProfileManager.getProfileByUserId(userId: number): table?
    return _cache[userId]
end

function ProfileManager.pushProfileToClient(player: Player)
    local profile = _cache[player.UserId]
    if not profile then return end

    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if not remotes then return end
    local events = remotes:FindFirstChild("Events")
    if not events then return end
    local re = events:FindFirstChild(Enums.RemoteEvent.ProfileUpdated) :: RemoteEvent?

    if re then
        re:FireClient(player, profile)
    end
end

-- ─── Auto-Save Loop & Shutdown Guard ──────────────────────────────────────────

function ProfileManager.startAutoSave()
    if _autoSaveThread then return end
    _autoSaveThread = task.spawn(function()
        while true do
            task.wait(300) -- Auto-save every 5 mins
            print("[ProfileManager] Running periodic auto-save for all online players...")
            for _, player in ipairs(Players:GetPlayers()) do
                ProfileManager.saveProfile(player)
            end
        end
    end)
end

-- Save all on server shutdown
game:BindToClose(function()
    print("[ProfileManager] Server shutting down! Saving all active player profiles...")
    for _, player in ipairs(Players:GetPlayers()) do
        ProfileManager.saveProfile(player)
    end
    task.wait(1)
end)

-- Self-register into _G
_G["ProfileManager"] = ProfileManager

print("[ProfileManager] Initialized.")
return ProfileManager
]====]
        results['ProfileManager'] = 'OK'
    else
        results['ProfileManager'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.ServerScriptService.Managers.SpinWheelManager end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.ServerScriptService.Managers end)
        if parentOk and parent then
            target = Instance.new('Script')
            target.Name = 'SpinWheelManager'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    SpinWheelManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Server-authoritative Lucky Spin wheel reward engine.

    RESPONSIBILITIES:
      • Server-side cooldown tracking (24h free spin timer via os.time())
      • Anti-exploit weighted slot rolling (client never decides outcome)
      • Duplicate cosmetic conversion into Coins (anti-inventory corruption)
      • Delivers Coins, XP, Emotes, Titles, and Cosmetics securely
      • Syncs state with ProfileManager & fires progression events

    Location in Studio: ServerScriptService > Managers > SpinWheelManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local SpinWheelManager = {}

local CFG_SPIN = GameConfig.LUCKY_SPIN
local _spinningPlayers: { [number]: boolean } = {} -- userId -> in-progress spin lock

-- ─── Helper: Roll Weighted Slot ───────────────────────────────────────────────
local function rollSlot(): table
    local slots = CFG_SPIN.SLOTS
    local totalWeight = 0
    for _, slot in ipairs(slots) do
        totalWeight += (slot.Weight or 1)
    end

    local roll = math.random(1, totalWeight)
    local current = 0
    for _, slot in ipairs(slots) do
        current += (slot.Weight or 1)
        if roll <= current then
            return slot
        end
    end

    return slots[1]
end

-- ─── Public API ───────────────────────────────────────────────────────────────

--- Returns the current spin eligibility, next free spin timestamp, and slot definitions.
function SpinWheelManager.getSpinStatus(player: Player): table
    local pm = _G.ProfileManager
    if not pm then
        return { CanFreeSpin = false, NextFreeSpinTimestamp = 0, RemainingSeconds = 0, SpinTokens = 0, Slots = CFG_SPIN.SLOTS }
    end

    local profile = pm.getProfile(player)
    if not profile or not profile.SpinData then
        return { CanFreeSpin = true, NextFreeSpinTimestamp = 0, RemainingSeconds = 0, SpinTokens = 0, Slots = CFG_SPIN.SLOTS }
    end

    local now = os.time()
    local lastSpin = profile.SpinData.LastFreeSpinTimestamp or 0
    local cooldown = CFG_SPIN.COOLDOWN_SECONDS or 86400
    local nextSpin = lastSpin + cooldown
    local remaining = math.max(0, nextSpin - now)
    local canFreeSpin = (remaining == 0)

    return {
        CanFreeSpin           = canFreeSpin,
        NextFreeSpinTimestamp = nextSpin,
        RemainingSeconds      = remaining,
        SpinTokens            = profile.SpinData.SpinTokens or 0,
        TotalSpins            = profile.SpinData.TotalSpins or 0,
        Slots                 = CFG_SPIN.SLOTS,
    }
end

--- Server-authoritative spin execution.
function SpinWheelManager.spinWheel(player: Player): table
    local userId = player.UserId
    if _spinningPlayers[userId] then
        return { Success = false, Error = "Spin already in progress. Please wait." }
    end

    local pm  = _G.ProfileManager
    local eco = _G.EconomyManager
    local lvl = _G.LevelManager
    local inv = _G.InventoryManager

    if not pm or not eco or not lvl or not inv then
        return { Success = false, Error = "Server systems initializing. Please try again." }
    end

    local profile = pm.getProfile(player)
    if not profile or not profile.SpinData then
        return { Success = false, Error = "Profile not found." }
    end

    -- Check cooldown & tokens
    local status = SpinWheelManager.getSpinStatus(player)
    local useToken = false

    if not status.CanFreeSpin then
        if (profile.SpinData.SpinTokens or 0) > 0 then
            useToken = true
        else
            return {
                Success          = false,
                Error            = ("Free spin on cooldown. Next free spin in %d minutes."):format(math.ceil(status.RemainingSeconds / 60)),
                RemainingSeconds = status.RemainingSeconds,
            }
        end
    end

    -- Acquire spin lock
    _spinningPlayers[userId] = true

    -- Roll winning slot server-side
    local winningSlot = rollSlot()
    local now = os.time()

    -- Consume cooldown or token
    if useToken then
        profile.SpinData.SpinTokens = math.max(0, (profile.SpinData.SpinTokens or 0) - 1)
    else
        profile.SpinData.LastFreeSpinTimestamp = now
    end
    profile.SpinData.TotalSpins = (profile.SpinData.TotalSpins or 0) + 1

    -- Deliver reward
    local convertedToCoins = false
    local coinAmountGranted = 0

    if winningSlot.Type == "Coins" then
        eco.grantCoins(player, winningSlot.Amount, "Lucky Spin: " .. winningSlot.Name)
        coinAmountGranted = winningSlot.Amount

    elseif winningSlot.Type == "XP" then
        lvl.grantXP(player, winningSlot.Amount, "Lucky Spin: " .. winningSlot.Name)

    elseif winningSlot.Type == "Cosmetic" or winningSlot.Type == "Emote" or winningSlot.Type == "Title" then
        local itemId = winningSlot.Id
        if profile.OwnedCosmetics and profile.OwnedCosmetics[itemId] then
            -- Duplicate item: convert to Coins to avoid inventory duplication
            convertedToCoins = true
            coinAmountGranted = CFG_SPIN.DUPLICATE_COIN_VALUE or 250
            eco.grantCoins(player, coinAmountGranted, "Lucky Spin (Duplicate Convert): " .. winningSlot.Name)
            print(("[SpinWheelManager] %s rolled duplicate '%s' — converted to %d Coins"):format(
                player.Name, itemId, coinAmountGranted))
        else
            inv.grantItem(player, itemId)
        end
    end

    -- Release spin lock
    _spinningPlayers[userId] = nil

    -- Push profile changes to client
    pm.pushProfileToClient(player)

    local nextTimestamp = profile.SpinData.LastFreeSpinTimestamp + (CFG_SPIN.COOLDOWN_SECONDS or 86400)

    print(("[SpinWheelManager] %s spun wheel: Slot %d (%s) | ConvertedCoins: %s"):format(
        player.Name, winningSlot.Index, winningSlot.Name, tostring(convertedToCoins)))

    return {
        Success               = true,
        SlotIndex             = winningSlot.Index,
        Reward                = winningSlot,
        ConvertedToCoins      = convertedToCoins,
        ConvertedCoinsAmount  = coinAmountGranted,
        NextFreeSpinTimestamp = nextTimestamp,
    }
end

-- ─── Wire Remote Functions ────────────────────────────────────────────────────
local function wireRemotes()
    local remotes   = ReplicatedStorage:WaitForChild("Remotes", 15)
    local functions = remotes:WaitForChild("Functions", 10)

    local getStatusRF = functions:WaitForChild(Enums.RemoteFunction.GetSpinStatus) :: RemoteFunction
    getStatusRF.OnServerInvoke = function(player: Player)
        return SpinWheelManager.getSpinStatus(player)
    end

    local spinRF = functions:WaitForChild(Enums.RemoteFunction.SpinWheel) :: RemoteFunction
    spinRF.OnServerInvoke = function(player: Player)
        return SpinWheelManager.spinWheel(player)
    end
end

task.spawn(wireRemotes)

-- Clean up locks on player leave
Players.PlayerRemoving:Connect(function(player: Player)
    _spinningPlayers[player.UserId] = nil
end)

-- Self-register in _G
_G["SpinWheelManager"] = SpinWheelManager

print("[SpinWheelManager] Initialized. Server-authoritative wheel active.")
return SpinWheelManager
]====]
        results['SpinWheelManager'] = 'OK'
    else
        results['SpinWheelManager'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.ServerScriptService.Managers.InventoryManager end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.ServerScriptService.Managers end)
        if parentOk and parent then
            target = Instance.new('Script')
            target.Name = 'InventoryManager'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    InventoryManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4: Player cosmetic inventory, ownership & equip manager.

    RESPONSIBILITIES:
      • Manages cosmetic ownership (Bats, Balls, Celebrations, Emotes, Titles, Nameplates)
      • Server-authoritative equip / unequip validation
      • Toggles favorite items
      • Interacts with ProfileManager

    Location in Studio: ServerScriptService > Managers > InventoryManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local InventoryManager = {}

local function getItemDefinition(itemId: string): table?
    -- 1. Shop Items
    if GameConfig.PROGRESSION and GameConfig.PROGRESSION.SHOP_ITEMS then
        for _, item in ipairs(GameConfig.PROGRESSION.SHOP_ITEMS) do
            if item.Id == itemId then return item end
        end
    end
    -- 2. Robux Cosmetics
    if GameConfig.MONETIZATION and GameConfig.MONETIZATION.ROBUX_COSMETICS then
        for _, item in ipairs(GameConfig.MONETIZATION.ROBUX_COSMETICS) do
            if item.ItemId == itemId then
                return {
                    Id          = item.ItemId,
                    Name        = item.Name,
                    Category    = item.Category,
                    Rarity      = item.Rarity,
                    Description = item.Description,
                    Icon        = item.Icon,
                }
            end
        end
    end
    -- 3. Lucky Spin Slots
    if GameConfig.LUCKY_SPIN and GameConfig.LUCKY_SPIN.SLOTS then
        for _, slot in ipairs(GameConfig.LUCKY_SPIN.SLOTS) do
            if slot.Id == itemId then
                return {
                    Id          = slot.Id,
                    Name        = slot.Name,
                    Category    = slot.Type == "Emote" and "Emote" or (slot.Type == "Title" and "Title" or "CricketBat"),
                    Rarity      = slot.Rarity or "Rare",
                    Description = "Won from the Lucky Spin Wheel!",
                    Icon        = slot.Icon,
                }
            end
        end
    end
    -- 4. Daily Rewards
    if GameConfig.PROGRESSION and GameConfig.PROGRESSION.DAILY_REWARDS then
        for _, r in ipairs(GameConfig.PROGRESSION.DAILY_REWARDS) do
            if r.Id == itemId then
                return {
                    Id          = r.Id,
                    Name        = r.Name,
                    Category    = r.Type == "Title" and "Title" or "CricketBat",
                    Rarity      = "Rare",
                    Description = "Daily login reward milestone.",
                    Icon        = r.Icon,
                }
            end
        end
    end
    -- 5. Bundles
    if GameConfig.MONETIZATION and GameConfig.MONETIZATION.BUNDLES then
        for _, b in ipairs(GameConfig.MONETIZATION.BUNDLES) do
            for _, item in ipairs(b.Items or {}) do
                if item.ItemId == itemId then
                    return {
                        Id          = item.ItemId,
                        Name        = item.Name,
                        Category    = item.Category,
                        Rarity      = "Epic",
                        Description = "Exclusive item from " .. b.Name,
                        Icon        = item.Icon,
                    }
                end
            end
        end
    end
    return nil
end

InventoryManager.getItemDefinition = getItemDefinition

function InventoryManager.getInventory(player: Player): table
    local pm = _G.ProfileManager
    if not pm then return { Owned = {}, Equipped = {}, Favorites = {}, ItemDetails = {} } end
    local profile = pm.getProfile(player)
    if not profile then return { Owned = {}, Equipped = {}, Favorites = {}, ItemDetails = {} } end

    local ownedMap = profile.OwnedCosmetics or {}
    local itemDetails = {}

    for itemId in pairs(ownedMap) do
        local def = getItemDefinition(itemId)
        if def then
            table.insert(itemDetails, def)
        end
    end

    return {
        Owned       = ownedMap,
        Equipped    = profile.EquippedCosmetics or {},
        Favorites   = profile.FavoriteCosmetics or {},
        ItemDetails = itemDetails,
    }
end

function InventoryManager.grantItem(player: Player, itemId: string): boolean
    local pm = _G.ProfileManager
    if not pm then return false end

    local profile = pm.getProfile(player)
    if not profile then return false end

    profile.OwnedCosmetics[itemId] = true

    local itemDef = getItemDefinition(itemId)
    if itemDef then
        if itemDef.Category == Enums.CosmeticCategory.Title then
            profile.OwnedTitles[itemId] = true
        elseif itemDef.Category == Enums.CosmeticCategory.Nameplate then
            profile.OwnedNameplates[itemId] = true
        end
    end

    print(("[InventoryManager] Granted cosmetic '%s' to %s"):format(itemId, player.Name))
    pm.pushProfileToClient(player)
    return true
end

function InventoryManager.equipItem(player: Player, itemId: string): boolean
    local pm = _G.ProfileManager
    if not pm then return false end

    local profile = pm.getProfile(player)
    if not profile then return false end

    if not profile.OwnedCosmetics[itemId] then
        warn(("[InventoryManager] Player %s tried to equip unowned item: %s"):format(player.Name, itemId))
        return false
    end

    local itemDef = getItemDefinition(itemId)
    if not itemDef then return false end

    local category = itemDef.Category
    profile.EquippedCosmetics[category] = itemId

    if category == Enums.CosmeticCategory.Title then
        profile.EquippedTitle = itemId
    elseif category == Enums.CosmeticCategory.Nameplate then
        profile.EquippedNameplate = itemId
    end

    print(("[InventoryManager] %s equipped %s (%s)"):format(player.Name, itemId, category))
    pm.pushProfileToClient(player)
    return true
end

function InventoryManager.unequipItem(player: Player, category: string): boolean
    local pm = _G.ProfileManager
    if not pm then return false end

    local profile = pm.getProfile(player)
    if not profile then return false end

    profile.EquippedCosmetics[category] = nil

    if category == Enums.CosmeticCategory.Title then
        profile.EquippedTitle = ""
    elseif category == Enums.CosmeticCategory.Nameplate then
        profile.EquippedNameplate = ""
    end

    print(("[InventoryManager] %s unequipped category %s"):format(player.Name, category))
    pm.pushProfileToClient(player)
    return true
end

function InventoryManager.toggleFavorite(player: Player, itemId: string): boolean
    local pm = _G.ProfileManager
    if not pm then return false end

    local profile = pm.getProfile(player)
    if not profile or not profile.OwnedCosmetics[itemId] then return false end

    if profile.FavoriteCosmetics[itemId] then
        profile.FavoriteCosmetics[itemId] = nil
    else
        profile.FavoriteCosmetics[itemId] = true
    end

    pm.pushProfileToClient(player)
    return true
end

-- Wire RemoteEvent handlers for Equip / Unequip
local function wireRemotes()
    local remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
    local events  = remotes:WaitForChild("Events", 10)

    local equipRE = events:WaitForChild(Enums.RemoteEvent.EquipItem) :: RemoteEvent
    equipRE.OnServerEvent:Connect(function(player: Player, payload: table)
        if typeof(payload) == "table" and payload.ItemId then
            InventoryManager.equipItem(player, payload.ItemId)
        end
    end)

    local unequipRE = events:WaitForChild(Enums.RemoteEvent.UnequipItem) :: RemoteEvent
    unequipRE.OnServerEvent:Connect(function(player: Player, payload: table)
        if typeof(payload) == "table" and payload.Category then
            InventoryManager.unequipItem(player, payload.Category)
        end
    end)
end

task.spawn(wireRemotes)

-- Self-register into _G
_G["InventoryManager"] = InventoryManager

print("[InventoryManager] Initialized.")
return InventoryManager
]====]
        results['InventoryManager'] = 'OK'
    else
        results['InventoryManager'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.ServerScriptService.Managers.ShopManager end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.ServerScriptService.Managers end)
        if parentOk and parent then
            target = Instance.new('Script')
            target.Name = 'ShopManager'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    ShopManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4: Coin-based cosmetic shop manager.

    RESPONSIBILITIES:
      • Serves shop catalog with ownership & affordability status
      • Validates coin purchases server-side (anti-exploit)
      • Deducts coins via EconomyManager & delivers item via InventoryManager
      • Previews items before purchasing

    Location in Studio: ServerScriptService > Managers > ShopManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local ShopManager = {}

local CATALOG = GameConfig.PROGRESSION.SHOP_ITEMS

local function getItem(itemId: string): table?
    for _, item in ipairs(CATALOG) do
        if item.Id == itemId then return item end
    end
    return nil
end

function ShopManager.getCatalog(player: Player): table
    local pm = _G.ProfileManager
    if not pm then return CATALOG end
    local profile = pm.getProfile(player)
    if not profile then return CATALOG end

    local userCoins = profile.Coins or 0
    local userOwned = profile.OwnedCosmetics or {}
    local userEquipped = profile.EquippedCosmetics or {}

    local result = {}
    for _, item in ipairs(CATALOG) do
        local isOwned = userOwned[item.Id] == true
        local isEquipped = userEquipped[item.Category] == item.Id
        table.insert(result, {
            Id          = item.Id,
            Name        = item.Name,
            Category    = item.Category,
            Rarity      = item.Rarity,
            Price       = item.Price,
            Description = item.Description,
            Icon        = item.Icon,
            Owned       = isOwned,
            Equipped    = isEquipped,
            CanAfford   = userCoins >= item.Price and not isOwned,
        })
    end

    return result
end

function ShopManager.purchaseItem(player: Player, itemId: string): boolean
    local item = getItem(itemId)
    if not item then
        warn(("[ShopManager] Invalid shop item purchase attempt by %s: %s"):format(player.Name, itemId))
        return false
    end

    local inv = _G.InventoryManager
    local eco = _G.EconomyManager
    local pm  = _G.ProfileManager
    if not inv or not eco or not pm then return false end

    local profile = pm.getProfile(player)
    if not profile then return false end

    if profile.OwnedCosmetics[itemId] then
        warn(("[ShopManager] Player %s already owns item: %s"):format(player.Name, itemId))
        return false
    end

    if profile.Coins < item.Price then
        warn(("[ShopManager] Player %s insufficient funds for %s"):format(player.Name, itemId))
        return false
    end

    -- Deduct coins
    local ok = eco.deductCoins(player, item.Price, "Shop Purchase: " .. item.Name)
    if not ok then return false end

    -- Grant item
    inv.grantItem(player, itemId)

    print(("[ShopManager] %s successfully purchased '%s' for %d coins."):format(player.Name, item.Name, item.Price))

    -- Send notification
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes then
        local events = remotes:FindFirstChild("Events")
        if events then
            local re = events:FindFirstChild(Enums.RemoteEvent.NotifyProgression) :: RemoteEvent?
            if re then
                re:FireClient(player, {
                    Title = "Item Purchased! 🎉",
                    Body  = item.Name .. " has been added to your inventory.",
                    Icon  = item.Icon or "🛒",
                    Duration = 4,
                    Color = Color3.fromRGB(60, 200, 90),
                })
            end
        end
    end

    return true
end

-- Wire PurchaseItem RemoteEvent
local function wireRemotes()
    local remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
    local events  = remotes:WaitForChild("Events", 10)
    local purchaseRE = events:WaitForChild(Enums.RemoteEvent.PurchaseItem) :: RemoteEvent

    purchaseRE.OnServerEvent:Connect(function(player: Player, payload: table)
        if typeof(payload) == "table" and payload.ItemId then
            ShopManager.purchaseItem(player, payload.ItemId)
        end
    end)
end

task.spawn(wireRemotes)

-- Self-register into _G
_G["ShopManager"] = ShopManager

print("[ShopManager] Initialized.")
return ShopManager
]====]
        results['ShopManager'] = 'OK'
    else
        results['ShopManager'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.ServerScriptService.Managers.MonetizationManager end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.ServerScriptService.Managers end)
        if parentOk and parent then
            target = Instance.new('Script')
            target.Name = 'MonetizationManager'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    MonetizationManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Server-authoritative Robux monetization handler.

    RESPONSIBILITIES:
      • ProcessReceipt handler for all Developer Products (Coin Bundles
        and Robux Cosmetics) — fully idempotent via two-layer check:
          1. DataStore-persisted processed receipt IDs (primary)
          2. In-profile ProcessedReceipts session cache (fast lookup)
      • Gamepass ownership detection on every player join
      • VIP perk auto-grant (exclusive title + nameplate)
      • Coin/XP boost multiplier API (consumed by RewardManager)
      • PromptRobuxPurchase client→server bridge (safe prompt forward)

    CRITICAL RULES:
      • NEVER grant a reward from a client request alone
      • ALL item grants go through InventoryManager / EconomyManager
      • ProcessReceipt MUST return PurchaseGranted even for known dupes
      • ProductId = 0 items are stubs — no prompt is issued

    Location in Studio: ServerScriptService > Managers > MonetizationManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local Players            = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService   = game:GetService("DataStoreService")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local MonetizationManager = {}

local CFG = GameConfig.MONETIZATION

-- ─── Lookup Maps (built once at startup) ─────────────────────────────────────
-- O(1) receipt routing: productId → definition table.

local _coinBundleMap: { [number]: table }    = {}
local _robuxCosmeticMap: { [number]: table } = {}
local _bundleMap: { [number]: table }        = {}

local function buildLookupMaps()
    for _, bundle in ipairs(CFG.COIN_BUNDLES or {}) do
        if bundle.ProductId ~= 0 then
            _coinBundleMap[bundle.ProductId] = bundle
        end
    end
    for _, cosmetic in ipairs(CFG.ROBUX_COSMETICS or {}) do
        if cosmetic.ProductId ~= 0 then
            _robuxCosmeticMap[cosmetic.ProductId] = cosmetic
        end
    end
    for _, b in ipairs(CFG.BUNDLES or {}) do
        if b.ProductId ~= 0 then
            _bundleMap[b.ProductId] = b
        end
    end
end
buildLookupMaps()

-- ─── DataStore — Receipt Idempotency (Primary Layer) ─────────────────────────
-- Persists processed purchase IDs so double-grants are impossible even if
-- the server crashes mid-receipt.

local _receiptStore: DataStore? = nil

local function getReceiptStore(): DataStore?
    if _receiptStore then return _receiptStore end
    local ok, result = pcall(function()
        return DataStoreService:GetDataStore(CFG.RECEIPT_DATASTORE_NAME)
    end)
    if ok then
        _receiptStore = result
        return _receiptStore
    end
    warn("[MonetizationManager] Could not open receipt DataStore:", result)
    return nil
end

local function buildReceiptKey(userId: number): string
    return CFG.RECEIPT_DATASTORE_KEY .. tostring(userId)
end

-- Returns the set of purchase IDs already processed for this user.
local function loadProcessedReceipts(userId: number): { [string]: boolean }
    local store = getReceiptStore()
    if not store then return {} end
    local ok, data = pcall(function()
        return store:GetAsync(buildReceiptKey(userId))
    end)
    if ok and type(data) == "table" then return data end
    return {}
end

-- Persists a processed purchase ID. Trims to the last 100 entries.
local function markReceiptProcessed(userId: number, purchaseId: string)
    local store = getReceiptStore()
    if not store then return end

    local key = buildReceiptKey(userId)
    local ok, err = pcall(function()
        store:UpdateAsync(key, function(existing)
            local t = (type(existing) == "table") and existing or {}
            t[purchaseId] = true
            -- Keep the most recent 100 IDs to avoid DataStore key bloat
            local ids = {}
            for k in pairs(t) do table.insert(ids, k) end
            if #ids > 100 then
                table.sort(ids)
                for i = 1, #ids - 100 do t[ids[i]] = nil end
            end
            return t
        end)
    end)
    if not ok then
        warn("[MonetizationManager] Failed to persist receipt:", err)
    end
end

-- ─── Reward Delivery Helpers ──────────────────────────────────────────────────

local function deliverCoinBundle(player: Player, bundle: table): boolean
    local eco = _G.EconomyManager
    if not eco then
        warn("[MonetizationManager] EconomyManager unavailable for coin delivery")
        return false
    end
    eco.grantCoins(player, bundle.Coins, "Robux Purchase: " .. bundle.Name)
    return true
end

local function deliverRobuxCosmetic(player: Player, cosmetic: table): boolean
    local inv = _G.InventoryManager
    local pm  = _G.ProfileManager
    if not inv or not pm then
        warn("[MonetizationManager] InventoryManager/ProfileManager unavailable")
        return false
    end

    local profile = pm.getProfile(player)
    if not profile then return false end

    -- Already owned: still succeed (idempotent)
    if profile.OwnedCosmetics[cosmetic.ItemId] then
        print(("[MonetizationManager] %s already owns %s — no re-grant."):format(
            player.Name, cosmetic.ItemId))
        return true
    end

    inv.grantItem(player, cosmetic.ItemId)
    return true
end

local function deliverBundle(player: Player, bundle: table): boolean
    local inv = _G.InventoryManager
    local eco = _G.EconomyManager
    local pm  = _G.ProfileManager
    if not inv or not pm then return false end

    -- Grant bonus coins if part of the bundle
    if bundle.Coins and bundle.Coins > 0 and eco then
        eco.grantCoins(player, bundle.Coins, "Bundle Reward: " .. bundle.Name)
    end

    -- Grant all bundled items
    for _, item in ipairs(bundle.Items or {}) do
        inv.grantItem(player, item.ItemId)
    end

    print(("[MonetizationManager] %s granted bundle '%s'"):format(player.Name, bundle.Name))
    return true
end

local function fireRobuxResult(player: Player, success: boolean, message: string)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if not remotes then return end
    local events = remotes:FindFirstChild("Events")
    if not events then return end
    local re = events:FindFirstChild(Enums.RemoteEvent.RobuxPurchaseResult) :: RemoteEvent?
    if re then
        re:FireClient(player, { Success = success, Message = message })
    end
end

-- ─── ProcessReceipt ───────────────────────────────────────────────────────────
-- The only place rewards are granted for Developer Product purchases.
--
-- Return PurchaseGranted  → Roblox marks receipt complete (never retried).
-- Return NotProcessedYet  → Roblox will retry (use on transient failures only).

local function processReceipt(receiptInfo: table): Enum.ProductPurchaseDecision
    local userId     = receiptInfo.PlayerId
    local productId  = receiptInfo.ProductId
    local purchaseId = tostring(receiptInfo.PurchaseId)

    -- Player may have left during purchase
    local player = Players:GetPlayerByUserId(userId)
    if not player then
        -- Nothing granted yet — ask Roblox to retry on next join
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    -- ── Layer 1: Session cache (fast, in-memory) ──────────────────────────────
    local pm = _G.ProfileManager
    if pm then
        local profile = pm.getProfile(player)
        if profile and profile.MonetizationData then
            if profile.MonetizationData.ProcessedReceipts[purchaseId] then
                print(("[MonetizationManager] Dupe receipt %s (session cache)."):format(purchaseId))
                return Enum.ProductPurchaseDecision.PurchaseGranted
            end
        end
    end

    -- ── Layer 2: DataStore idempotency check ──────────────────────────────────
    local stored = loadProcessedReceipts(userId)
    if stored[purchaseId] then
        print(("[MonetizationManager] Dupe receipt %s (DataStore)."):format(purchaseId))
        -- Sync into session cache
        if pm then
            local profile = pm.getProfile(player)
            if profile and profile.MonetizationData then
                profile.MonetizationData.ProcessedReceipts[purchaseId] = true
            end
        end
        return Enum.ProductPurchaseDecision.PurchaseGranted
    end

    -- ── Identify and grant product ────────────────────────────────────────────
    local granted       = false
    local rewardMessage = ""

    local bundle = _coinBundleMap[productId]
    if bundle then
        granted = deliverCoinBundle(player, bundle)
        if granted then
            rewardMessage = bundle.Label .. " added to your wallet! 🪙"
            if pm then
                local profile = pm.getProfile(player)
                if profile and profile.MonetizationData then
                    profile.MonetizationData.TotalRobuxSpent += (receiptInfo.CurrencySpent or 0)
                end
            end
        end
    else
        local cosmetic = _robuxCosmeticMap[productId]
        if cosmetic then
            granted = deliverRobuxCosmetic(player, cosmetic)
            if granted then
                rewardMessage = cosmetic.Name .. " added to inventory! " .. (cosmetic.Icon or "🎉")
            end
        else
            local bundleOffer = _bundleMap[productId]
            if bundleOffer then
                granted = deliverBundle(player, bundleOffer)
                if granted then
                    rewardMessage = bundleOffer.Name .. " unlocked! " .. (bundleOffer.Icon or "🏆")
                end
            else
                -- Unknown product — return Granted to stop infinite retries
                warn(("[MonetizationManager] Unknown ProductId %d from %s — granting anyway."):format(
                    productId, player.Name))
                return Enum.ProductPurchaseDecision.PurchaseGranted
            end
        end
    end

    if not granted then
        -- Transient failure — ask Roblox to retry later
        warn(("[MonetizationManager] Grant failed for %s product %d — will retry."):format(
            player.Name, productId))
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    -- ── Mark processed in both layers ─────────────────────────────────────────
    markReceiptProcessed(userId, purchaseId)
    if pm then
        local profile = pm.getProfile(player)
        if profile and profile.MonetizationData then
            profile.MonetizationData.ProcessedReceipts[purchaseId] = true
        end
    end

    print(("[MonetizationManager] Receipt %s processed — ProductId %d for %s"):format(
        purchaseId, productId, player.Name))

    fireRobuxResult(player, true, rewardMessage)
    return Enum.ProductPurchaseDecision.PurchaseGranted
end

MarketplaceService.ProcessReceipt = processReceipt

-- ─── Gamepass Detection ───────────────────────────────────────────────────────
-- Runs for every player join. Applies VIP perks and sets boost flags.

local function applyGamepassPerks(player: Player)
    -- Wait for ProfileManager and the player's profile to be ready
    local pm  = _G.ProfileManager
    local inv = _G.InventoryManager
    local retries = 0
    while (not pm or not pm.getProfile(player)) and retries < 12 do
        task.wait(0.5)
        pm  = _G.ProfileManager
        inv = _G.InventoryManager
        retries += 1
    end

    if not pm then
        warn("[MonetizationManager] ProfileManager unavailable — skipping gamepass check for " .. player.Name)
        return
    end

    local profile = pm.getProfile(player)
    if not profile or not profile.MonetizationData then return end

    local md      = profile.MonetizationData
    local changed = false

    for _, pass in ipairs(CFG.GAMEPASSES) do
        if pass.PassId == 0 then continue end -- Stub, skip

        local owns = false
        local ok, result = pcall(function()
            return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.PassId)
        end)
        if ok then owns = result end

        if pass.Perk == "VIP" and owns ~= md.IsVIP then
            md.IsVIP = owns
            changed  = true
            if owns and inv then
                -- Auto-grant VIP exclusive cosmetics on first detection
                local perks = CFG.VIP_PERKS
                if perks.ExclusiveTitleId and not profile.OwnedCosmetics[perks.ExclusiveTitleId] then
                    inv.grantItem(player, perks.ExclusiveTitleId)
                end
                if perks.ExclusiveNameplateId and not profile.OwnedCosmetics[perks.ExclusiveNameplateId] then
                    inv.grantItem(player, perks.ExclusiveNameplateId)
                end
                print(("[MonetizationManager] VIP perks applied for %s"):format(player.Name))
            end

        elseif pass.Perk == "CoinBoost" and owns ~= md.HasCoinBoost then
            md.HasCoinBoost = owns
            changed = true

        elseif pass.Perk == "XPBoost" and owns ~= md.HasXPBoost then
            md.HasXPBoost = owns
            changed = true
        end
    end

    if changed then pm.pushProfileToClient(player) end

    -- Fire VIPStatusUpdate so HUD reacts immediately
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes then
        local events = remotes:FindFirstChild("Events")
        if events then
            local re = events:FindFirstChild(Enums.RemoteEvent.VIPStatusUpdate) :: RemoteEvent?
            if re then
                re:FireClient(player, {
                    IsVIP        = md.IsVIP,
                    HasCoinBoost = md.HasCoinBoost,
                    HasXPBoost   = md.HasXPBoost,
                })
            end
        end
    end

    print(("[MonetizationManager] Gamepass check done for %s | VIP=%s Coins=%s XP=%s"):format(
        player.Name, tostring(md.IsVIP), tostring(md.HasCoinBoost), tostring(md.HasXPBoost)))
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function MonetizationManager.getVIPStatus(player: Player): table
    local pm = _G.ProfileManager
    if not pm then return { IsVIP = false, HasCoinBoost = false, HasXPBoost = false } end
    local profile = pm.getProfile(player)
    if not profile or not profile.MonetizationData then
        return { IsVIP = false, HasCoinBoost = false, HasXPBoost = false }
    end
    local md = profile.MonetizationData
    return { IsVIP = md.IsVIP, HasCoinBoost = md.HasCoinBoost, HasXPBoost = md.HasXPBoost }
end

-- Called by RewardManager to scale EARNED match coins. Default = 1.0.
function MonetizationManager.getCoinMultiplier(player: Player): number
    local pm = _G.ProfileManager
    if not pm then return 1.0 end
    local profile = pm.getProfile(player)
    if profile and profile.MonetizationData and profile.MonetizationData.HasCoinBoost then
        return CFG.COIN_BOOST_MULTIPLIER
    end
    return 1.0
end

-- Called by RewardManager to scale EARNED match XP. Default = 1.0.
function MonetizationManager.getXPMultiplier(player: Player): number
    local pm = _G.ProfileManager
    if not pm then return 1.0 end
    local profile = pm.getProfile(player)
    if profile and profile.MonetizationData and profile.MonetizationData.HasXPBoost then
        return CFG.XP_BOOST_MULTIPLIER
    end
    return 1.0
end

-- Returns the Robux catalog enriched with ownership & active flags.
function MonetizationManager.getRobuxCatalog(player: Player): table
    local pm    = _G.ProfileManager
    local owned: { [string]: boolean } = {}
    if pm then
        local profile = pm.getProfile(player)
        owned = (profile and profile.OwnedCosmetics) or {}
    end

    -- Coin Bundles
    local bundles = {}
    for _, b in ipairs(CFG.COIN_BUNDLES) do
        table.insert(bundles, {
            ProductId  = b.ProductId,
            Name       = b.Name,
            Coins      = b.Coins,
            Label      = b.Label,
            RobuxLabel = b.RobuxLabel,
            Type       = "CoinBundle",
        })
    end

    -- Robux Cosmetics
    local cosmetics = {}
    for _, c in ipairs(CFG.ROBUX_COSMETICS) do
        table.insert(cosmetics, {
            ProductId   = c.ProductId,
            ItemId      = c.ItemId,
            Name        = c.Name,
            Category    = c.Category,
            Rarity      = c.Rarity,
            Description = c.Description,
            Icon        = c.Icon,
            Owned       = owned[c.ItemId] == true,
            Type        = "Cosmetic",
        })
    end

    -- Gamepasses
    local vip = MonetizationManager.getVIPStatus(player)
    local passes = {}
    for _, p in ipairs(CFG.GAMEPASSES) do
        local active = false
        if p.Perk == "VIP"       then active = vip.IsVIP        end
        if p.Perk == "CoinBoost" then active = vip.HasCoinBoost end
        if p.Perk == "XPBoost"   then active = vip.HasXPBoost   end
        table.insert(passes, {
            PassId = p.PassId,
            Name   = p.Name,
            Perk   = p.Perk,
            Label  = p.Label,
            Icon   = p.Icon,
            Active = active,
            Type   = "Gamepass",
        })
    end

    -- Bundles
    local bundlesList = {}
    for _, b in ipairs(CFG.BUNDLES or {}) do
        local itemsWithOwned = {}
        local allOwned = true
        for _, it in ipairs(b.Items or {}) do
            local isOwned = (owned[it.ItemId] == true)
            if not isOwned then allOwned = false end
            table.insert(itemsWithOwned, {
                ItemId   = it.ItemId,
                Name     = it.Name,
                Icon     = it.Icon,
                Category = it.Category,
                Owned    = isOwned,
            })
        end
        table.insert(bundlesList, {
            ProductId   = b.ProductId,
            BundleId    = b.BundleId,
            Name        = b.Name,
            RobuxLabel  = b.RobuxLabel,
            ValueLabel  = b.ValueLabel,
            Icon        = b.Icon,
            Description = b.Description,
            Coins       = b.Coins,
            Items       = itemsWithOwned,
            AllOwned    = allOwned,
            Type        = "Bundle",
        })
    end

    return {
        CoinBundles    = bundles,
        RobuxCosmetics = cosmetics,
        Gamepasses     = passes,
        Bundles        = bundlesList,
    }
end

-- Safe prompt forwarding. Server calls MarketplaceService — never the client.
function MonetizationManager.promptCoinBundle(player: Player, bundleIndex: number)
    local bundle = CFG.COIN_BUNDLES[bundleIndex]
    if not bundle then return end
    if bundle.ProductId == 0 then
        warn("[MonetizationManager] Bundle ProductId is 0 (stub).")
        return
    end
    pcall(function()
        MarketplaceService:PromptProductPurchase(player, bundle.ProductId)
    end)
end

function MonetizationManager.promptBundle(player: Player, bundleId: string)
    local target: table? = nil
    for _, b in ipairs(CFG.BUNDLES or {}) do
        if b.BundleId == bundleId then target = b; break end
    end
    if not target or target.ProductId == 0 then
        warn("[MonetizationManager] Cannot prompt bundle — unknown bundle or stub ProductId: " .. tostring(bundleId))
        return
    end
    pcall(function()
        MarketplaceService:PromptProductPurchase(player, target.ProductId)
    end)
end

function MonetizationManager.promptRobuxCosmetic(player: Player, itemId: string)
    local target: table? = nil
    for _, c in ipairs(CFG.ROBUX_COSMETICS) do
        if c.ItemId == itemId then target = c; break end
    end
    if not target or target.ProductId == 0 then
        warn("[MonetizationManager] Cannot prompt — unknown item or stub ProductId: " .. tostring(itemId))
        return
    end
    -- Do not re-prompt for owned items
    local pm = _G.ProfileManager
    if pm then
        local profile = pm.getProfile(player)
        if profile and profile.OwnedCosmetics[itemId] then return end
    end
    pcall(function()
        MarketplaceService:PromptProductPurchase(player, target.ProductId)
    end)
end

function MonetizationManager.promptGamepass(player: Player, perk: string)
    local target: table? = nil
    for _, p in ipairs(CFG.GAMEPASSES) do
        if p.Perk == perk then target = p; break end
    end
    if not target or target.PassId == 0 then
        warn("[MonetizationManager] Cannot prompt — unknown perk or stub PassId: " .. tostring(perk))
        return
    end
    pcall(function()
        MarketplaceService:PromptGamePassPurchase(player, target.PassId)
    end)
end

-- ─── Remote Wiring ────────────────────────────────────────────────────────────

local function wireRemotes()
    local remotes   = ReplicatedStorage:WaitForChild("Remotes", 15)
    local events    = remotes:WaitForChild("Events", 10)
    local functions = remotes:WaitForChild("Functions", 10)

    -- Client → Server: PromptRobuxPurchase
    -- Payload: { Type="CoinBundle"|"Cosmetic"|"Gamepass", Index/ItemId/Perk }
    local promptRE = events:WaitForChild(Enums.RemoteEvent.PromptRobuxPurchase) :: RemoteEvent
    promptRE.OnServerEvent:Connect(function(player: Player, payload: table)
        if typeof(payload) ~= "table" then return end
        if payload.Type == "CoinBundle" and type(payload.Index) == "number" then
            MonetizationManager.promptCoinBundle(player, payload.Index)
        elseif payload.Type == "Cosmetic" and type(payload.ItemId) == "string" then
            MonetizationManager.promptRobuxCosmetic(player, payload.ItemId)
        elseif payload.Type == "Gamepass" and type(payload.Perk) == "string" then
            MonetizationManager.promptGamepass(player, payload.Perk)
        else
            warn(("[MonetizationManager] Unknown PromptRobuxPurchase payload from %s"):format(player.Name))
        end
    end)

    -- RemoteFunction: GetRobuxCatalog
    local catalogRF = functions:WaitForChild(Enums.RemoteFunction.GetRobuxCatalog) :: RemoteFunction
    catalogRF.OnServerInvoke = function(player: Player)
        return MonetizationManager.getRobuxCatalog(player)
    end

    -- RemoteFunction: GetVIPStatus
    local vipRF = functions:WaitForChild(Enums.RemoteFunction.GetVIPStatus) :: RemoteFunction
    vipRF.OnServerInvoke = function(player: Player)
        return MonetizationManager.getVIPStatus(player)
    end
end

-- ─── Player Join Hook ─────────────────────────────────────────────────────────

Players.PlayerAdded:Connect(function(player: Player)
    task.spawn(applyGamepassPerks, player)
end)

-- Handle players already in-game (edge case: late script execution)
for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(applyGamepassPerks, player)
end

-- ─── Initialise ───────────────────────────────────────────────────────────────

task.spawn(wireRemotes)

_G["MonetizationManager"] = MonetizationManager

print("[MonetizationManager] Initialized. ProcessReceipt handler active.")
return MonetizationManager
]====]
        results['MonetizationManager'] = 'OK'
    else
        results['MonetizationManager'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.ServerScriptService.Services.RemoteService end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.ServerScriptService.Services end)
        if parentOk and parent then
            target = Instance.new('Script')
            target.Name = 'RemoteService'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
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
local remotesFolder    = Instance.new("Folder")
remotesFolder.Name     = "Remotes"
remotesFolder.Parent   = ReplicatedStorage

local eventsFolder     = Instance.new("Folder")
eventsFolder.Name      = "Events"
eventsFolder.Parent    = remotesFolder

local functionsFolder  = Instance.new("Folder")
functionsFolder.Name   = "Functions"
functionsFolder.Parent = remotesFolder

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
}

for _, name in ipairs(allEventNames) do
    if name then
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
}

for _, name in ipairs(allFunctionNames) do
    if name then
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

-- GetLeaderboardData — returns placeholder rows until DataStore is wired
local leaderboardRF = functionsFolder:WaitForChild(Enums.RemoteFunction.GetLeaderboardData) :: RemoteFunction
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("GameConfig"))

leaderboardRF.OnServerInvoke = function(_player: Player, boardName: string)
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

print("[RemoteService] All remotes created.")
]====]
        results['RemoteService'] = 'OK'
    else
        results['RemoteService'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.ServerScriptService.Systems.InteractionSystem end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.ServerScriptService.Systems end)
        if parentOk and parent then
            target = Instance.new('Script')
            target.Name = 'InteractionSystem'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    InteractionSystem.server.lua
    ══════════════════════════════════════════════════════════════════
    Server-side proximity detection for interactable objects.

    Tagged objects (via CollectionService) are continuously monitored.
    When any player is within GameConfig.INTERACTION_RADIUS of a tagged
    part, an AreaEntered RemoteEvent is fired to that player's client.
    The client-side InteractionController handles showing the prompt UI.

    Handles:
      • Polling proximity each heartbeat tick
      • Firing AreaEntered / leaving events to clients
      • Listening for InteractObject events from clients (routes to
        appropriate handler; gameplay handlers added in Phase 2)

    Location in Studio: ServerScriptService > Systems > InteractionSystem
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local CollectionService  = game:GetService("CollectionService")
local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local Remotes    = ReplicatedStorage:WaitForChild("Remotes", 15)
local Events     = Remotes:WaitForChild("Events", 10)
local areaRE     = Events:WaitForChild(Enums.RemoteEvent.AreaEntered,    10) :: RemoteEvent
local interactRE = Events:WaitForChild(Enums.RemoteEvent.InteractObject, 10) :: RemoteEvent
local notifyRE   = Events:WaitForChild(Enums.RemoteEvent.NotificationPush, 10) :: RemoteEvent

local RADIUS = GameConfig.INTERACTION_RADIUS

-- Build lookup: tag → interactable config
local tagLookup: { [string]: { [string]: any } } = {}
for _, def in ipairs(GameConfig.INTERACTABLES) do
    tagLookup[def.Tag] = def
end

-- Per-player state: which tags the player is currently "inside"
-- playerState[player] = { [tag] = true }
local playerState: { [Player]: { [string]: boolean } } = {}

Players.PlayerAdded:Connect(function(player)
    playerState[player] = {}
end)
Players.PlayerRemoving:Connect(function(player)
    playerState[player] = nil
end)

-- Initialise already-present players
for _, player in ipairs(Players:GetPlayers()) do
    playerState[player] = {}
end

-- ─── Proximity Loop ───────────────────────────────────────────────────────────
-- Runs every 0.2 s (5 Hz) — sufficient for proximity checks.
local POLL_INTERVAL = 0.2
local accumulator   = 0

RunService.Heartbeat:Connect(function(dt)
    accumulator += dt
    if accumulator < POLL_INTERVAL then return end
    accumulator = 0

    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        if not character then continue end
        local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
        if not hrp then continue end

        local state = playerState[player]
        if not state then continue end

        local playerPos = hrp.Position

        for tag, def in pairs(tagLookup) do
            -- Collect all parts with this tag
            local tagged = CollectionService:GetTagged(tag)
            local inRange = false

            for _, part in ipairs(tagged) do
                if part:IsA("BasePart") then
                    local dist = (part.Position - playerPos).Magnitude
                    if dist <= RADIUS then
                        inRange = true
                        break
                    end
                end
            end

            if inRange and not state[tag] then
                -- Entered range — notify client
                state[tag] = true
                areaRE:FireClient(player, { Tag = tag, Label = def.Label, Icon = def.Icon, Entered = true })

            elseif not inRange and state[tag] then
                -- Left range — notify client
                state[tag] = nil
                areaRE:FireClient(player, { Tag = tag, Label = def.Label, Icon = def.Icon, Entered = false })
            end
        end
    end
end)

-- ─── Handle Interact Requests from Clients ────────────────────────────────────
interactRE.OnServerEvent:Connect(function(player: Player, tag: string)
    -- Safety: confirm player is actually in range before acting
    local character = player.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
    if not hrp then return end

    local tagged = CollectionService:GetTagged(tag)
    local inRange = false
    for _, part in ipairs(tagged) do
        if part:IsA("BasePart") then
            if (part.Position - hrp.Position).Magnitude <= RADIUS * 1.5 then
                inRange = true
                break
            end
        end
    end

    if not inRange then return end

    -- Route to specific handlers
    if tag == "QueueRanked" or tag == "QueueTeam2v2" or tag == "QueueTeam3v3" then
        local queueType
        if tag == "QueueRanked" then
            queueType = Enums.QueueType.Ranked
        elseif tag == "QueueTeam2v2" then
            queueType = Enums.QueueType.Team2v2
        elseif tag == "QueueTeam3v3" then
            queueType = Enums.QueueType.Team3v3
        end
        
        local qm = _G.QueueManager
        if qm then
            local ok, err = qm.joinQueue(player, queueType)
            if not ok and err then
                notifyRE:FireClient(player, {
                    Title = "Queue Warning",
                    Body  = err,
                    Icon  = "⚠️",
                    Color = Color3.fromRGB(220, 60, 60),
                })
            end
        end

    elseif tag == "PracticeEntrance" then
        notifyRE:FireClient(player, {
            Title = "Practice Nets",
            Body  = "Starting Practice Match against CPU Bot...",
            Icon  = "🏏",
            Color = Color3.fromRGB(60, 200, 90),
        })
        task.delay(1, function()
            local cgs = _G.CricketGameplayService
            if cgs and cgs.startSoloTest then
                cgs.startSoloTest(player)
            end
        end)

    elseif tag == "ShopEntrance" then
        -- Opened directly on client via SignalBus, server confirms
        print(("[InteractionSystem] %s interacted with Shop Entrance"):format(player.Name))

    elseif tag == "LuckySpinArea" then
        -- Opened directly on client via SignalBus, server confirms
        print(("[InteractionSystem] %s interacted with Lucky Spin Area"):format(player.Name))

    elseif tag == "TournamentGate" then
        notifyRE:FireClient(player, {
            Title = "Tournament",
            Body  = "Tournaments launching next update!",
            Icon  = "🏆",
        })

    elseif tag == "Bench" then
        -- Could trigger a sit animation in Phase 2
        notifyRE:FireClient(player, {
            Title = "Relaxing...",
            Body  = "Enjoy the view!",
            Icon  = "🪑",
        })
    end
end)

print("[InteractionSystem] Running.")
]====]
        results['InteractionSystem'] = 'OK'
    else
        results['InteractionSystem'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI.SpinWheelUI end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI end)
        if parentOk and parent then
            target = Instance.new('ModuleScript')
            target.Name = 'SpinWheelUI'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    SpinWheelUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Lucky Spin Wheel client UI & animation controller.

    RESPONSIBILITIES:
      • Displays 2D circular spin wheel with 8 configurable reward slots
      • Free spin countdown timer & spin token indicators
      • Smooth easing spin animation landing on server-selected slot
      • Reward reveal celebration modal with duplicate conversion badge
      • Anti-spam button debouncing

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > SpinWheelUI
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local TweenUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))

local SpinWheelUI = {}
local _initialized = false

local _screenGui: ScreenGui?     = nil
local _mainPanel: Frame?         = nil
local _wheelContainer: Frame?    = nil
local _spinButton: TextButton?   = nil
local _timerLabel: TextLabel?    = nil
local _statusData: table         = { CanFreeSpin = true, RemainingSeconds = 0, NextFreeSpinTimestamp = 0, SpinTokens = 0 }
local _isSpinning: boolean       = false
local _currentAngle: number      = 0

local THEME = {
    BG       = Color3.fromRGB(12, 12, 24),
    Panel    = Color3.fromRGB(20, 20, 40),
    Gold     = Color3.fromRGB(255, 215, 0),
    GoldDark = Color3.fromRGB(180, 140, 0),
    White    = Color3.fromRGB(240, 240, 255),
    Grey     = Color3.fromRGB(150, 155, 180),
    Border   = Color3.fromRGB(50, 55, 95),
    Green    = Color3.fromRGB(40, 180, 80),
}

local function frame(parent, name, size, pos, color, alpha)
    local f = Instance.new("Frame")
    f.Name = name; f.Size = size; f.Position = pos or UDim2.new()
    f.BackgroundColor3 = color or THEME.Panel; f.BackgroundTransparency = alpha or 0
    f.BorderSizePixel = 0; f.Parent = parent; return f
end

local function label(parent, name, text, size, pos, color, fontSize, xAlign)
    local l = Instance.new("TextLabel")
    l.Name = name; l.Size = size; l.Position = pos or UDim2.new()
    l.Text = text; l.TextColor3 = color or THEME.White
    l.TextSize = fontSize or 14; l.Font = Enum.Font.GothamBold
    l.BackgroundTransparency = 1; l.TextXAlignment = xAlign or Enum.TextXAlignment.Center
    l.Parent = parent; return l
end

local function corner(parent, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = parent; return c
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke"); s.Color = color or THEME.Gold; s.Thickness = thickness or 1.5; s.Parent = parent; return s
end

-- ─── Build Screen ─────────────────────────────────────────────────────────────
local function buildScreen()
    if _screenGui then return end

    local sg = Instance.new("ScreenGui")
    sg.Name           = "LuckySpinGui"
    sg.ResetOnSpawn   = false
    sg.DisplayOrder   = 25
    sg.Enabled        = false
    sg.IgnoreGuiInset = true
    sg.Parent         = PlayerGui
    _screenGui        = sg

    -- Dim Backdrop
    local backdrop = frame(sg, "Backdrop", UDim2.new(1, 0, 1, 0), UDim2.new(), Color3.new(0,0,0), 0.55)
    local backBtn = Instance.new("TextButton")
    backBtn.Size = UDim2.new(1, 0, 1, 0)
    backBtn.BackgroundTransparency = 1
    backBtn.Text = ""
    backBtn.Parent = backdrop
    backBtn.Activated:Connect(function()
        if not _isSpinning then SpinWheelUI.close() end
    end)

    -- Main Container
    local main = frame(sg, "MainPanel", UDim2.new(0, 620, 0, 640), UDim2.new(0.5, -310, 0.5, -320), THEME.Panel, 0)
    corner(main, 20)
    stroke(main, THEME.Gold, 2.5)
    _mainPanel = main

    -- Header
    label(main, "Title", "🎰  LUCKY SPIN WHEEL", UDim2.new(1, 0, 0, 44), UDim2.new(0, 0, 0, 12), THEME.Gold, 22)
    label(main, "Sub", "Spin daily for free Coins, XP, Emotes & Exclusive Gear!", UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 0, 52), THEME.Grey, 13)

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 38, 0, 38)
    closeBtn.Position = UDim2.new(1, -48, 0, 14)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = THEME.Gold
    closeBtn.TextSize = 20
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = main
    corner(closeBtn, 12)
    closeBtn.Activated:Connect(function()
        if not _isSpinning then SpinWheelUI.close() end
    end)

    -- Wheel Outer Frame
    local wheelFrame = frame(main, "WheelContainer", UDim2.new(0, 360, 0, 360), UDim2.new(0.5, -180, 0, 84), Color3.fromRGB(15, 15, 30), 0)
    corner(wheelFrame, 180)
    stroke(wheelFrame, THEME.Gold, 4)
    _wheelContainer = wheelFrame

    -- Build 8 Wheel Slots (rotated slices inside wheelContainer)
    local slots = (GameConfig.LUCKY_SPIN and GameConfig.LUCKY_SPIN.SLOTS) or {}
    local numSlots = #slots > 0 and #slots or 8
    local anglePerSlot = 360 / numSlots

    for i, slot in ipairs(slots) do
        local slotHolder = frame(wheelFrame, "SlotHolder_" .. i, UDim2.new(1, 0, 1, 0), UDim2.new(), Color3.new(0,0,0), 1)
        slotHolder.Rotation = (i - 1) * anglePerSlot

        -- Item badge positioned outward
        local badge = frame(slotHolder, "Badge", UDim2.new(0, 100, 0, 70), UDim2.new(0.5, -50, 0, 18), slot.Color or Color3.fromRGB(40, 50, 80), 0.15)
        corner(badge, 8)
        stroke(badge, slot.Color or THEME.Gold, 1.5)

        label(badge, "Icon", slot.Icon or "🎁", UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 6), THEME.White, 24)
        local nameLabel = label(badge, "Name", slot.Name or "Reward", UDim2.new(1, -4, 0, 24), UDim2.new(0, 2, 0, 38), THEME.White, 11)
        nameLabel.TextWrapped = true
    end

    -- Centre Hub Cap
    local hub = frame(main, "WheelHub", UDim2.new(0, 70, 0, 70), UDim2.new(0.5, -35, 0, 229), THEME.Gold, 0)
    corner(hub, 35)
    stroke(hub, THEME.White, 2)
    label(hub, "HubIcon", "⭐", UDim2.new(1, 0, 1, 0), UDim2.new(), THEME.Panel, 28)

    -- Pointer Arrow (Top of wheel pointing DOWN)
    local pointer = frame(main, "Pointer", UDim2.new(0, 36, 0, 44), UDim2.new(0.5, -18, 0, 68), Color3.fromRGB(255, 60, 60), 0)
    corner(pointer, 6)
    stroke(pointer, THEME.White, 2)
    label(pointer, "Arrow", "▼", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 2), THEME.White, 24)

    -- Status & Timer Area
    _timerLabel = label(main, "TimerLabel", "Free Spin Available!", UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 460), THEME.Gold, 14)

    -- Spin Action Button
    local spinBtn = Instance.new("TextButton")
    spinBtn.Name = "SpinButton"
    spinBtn.Size = UDim2.new(0, 280, 0, 52)
    spinBtn.Position = UDim2.new(0.5, -140, 0, 495)
    spinBtn.Text = "SPIN NOW! 🎰"
    spinBtn.TextColor3 = THEME.BG
    spinBtn.TextSize = 18
    spinBtn.Font = Enum.Font.GothamBold
    spinBtn.BackgroundColor3 = THEME.Gold
    spinBtn.BorderSizePixel = 0
    spinBtn.Parent = main
    corner(spinBtn, 14)
    stroke(spinBtn, THEME.White, 1.5)
    _spinButton = spinBtn

    spinBtn.Activated:Connect(function()
        SpinWheelUI.requestSpin()
    end)

    -- Bottom tip
    label(main, "Tip", "Duplicate cosmetics won on the wheel automatically convert to Coins!", UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 1, -36), THEME.Grey, 11)
end

-- ─── Format Time Helper ───────────────────────────────────────────────────────
local function formatTime(seconds: number): string
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    return string.format("%02d:%02d:%02d", h, m, s)
end

-- ─── Update UI State ─────────────────────────────────────────────────────────
local function updateStatusUI()
    if not _spinButton or not _timerLabel then return end

    local now = os.time()
    local nextSpin = _statusData.NextFreeSpinTimestamp or 0
    local remaining = math.max(0, nextSpin - now)
    local canFreeSpin = (remaining == 0) or (_statusData.CanFreeSpin == true)
    local tokens = _statusData.SpinTokens or 0

    if _isSpinning then
        _spinButton.Text = "SPINNING... 🎲"
        _spinButton.BackgroundColor3 = Color3.fromRGB(100, 100, 130)
        _timerLabel.Text = "Good luck!"
        _timerLabel.TextColor3 = THEME.Gold
        return
    end

    if canFreeSpin then
        _spinButton.Text = "FREE SPIN! 🎰"
        _spinButton.TextColor3 = THEME.BG
        _spinButton.BackgroundColor3 = THEME.Gold
        _timerLabel.Text = "✨ Free Spin Available Now!"
        _timerLabel.TextColor3 = THEME.Green
    elseif tokens > 0 then
        _spinButton.Text = ("USE TOKEN (%d) 🎟️"):format(tokens)
        _spinButton.TextColor3 = THEME.White
        _spinButton.BackgroundColor3 = THEME.Green
        _timerLabel.Text = ("Next Free Spin in: %s"):format(formatTime(remaining))
        _timerLabel.TextColor3 = THEME.Grey
    else
        _spinButton.Text = "ON COOLDOWN ⏳"
        _spinButton.TextColor3 = THEME.Grey
        _spinButton.BackgroundColor3 = Color3.fromRGB(45, 50, 75)
        _timerLabel.Text = ("Next Free Spin in: %s"):format(formatTime(remaining))
        _timerLabel.TextColor3 = THEME.Grey
    end
end

-- ─── Live Timer Heartbeat ─────────────────────────────────────────────────────
RunService.Heartbeat:Connect(function()
    if _screenGui and _screenGui.Enabled and not _isSpinning then
        updateStatusUI()
    end
end)

-- ─── Celebration Reward Modal ─────────────────────────────────────────────────
local function showRewardCelebration(reward: table, convertedToCoins: boolean, convertedAmount: number)
    local sg = _screenGui
    if not sg then return end

    local modal = frame(sg, "CelebrationModal", UDim2.new(0, 420, 0, 320), UDim2.new(0.5, -210, 0.5, -160), THEME.Panel, 0)
    corner(modal, 18)
    stroke(modal, THEME.Gold, 3)

    label(modal, "Congrats", "🎉 YOU WON! 🎉", UDim2.new(1, 0, 0, 36), UDim2.new(0, 0, 0, 16), THEME.Gold, 22)
    label(modal, "Icon", reward.Icon or "🎁", UDim2.new(1, 0, 0, 60), UDim2.new(0, 0, 0, 60), THEME.White, 52)
    label(modal, "Name", reward.Name or "Reward", UDim2.new(1, -20, 0, 26), UDim2.new(0, 10, 0, 126), THEME.White, 18)

    if convertedToCoins then
        local sub = label(modal, "ConvertBadge", ("(Already Owned! Converted to +%d Coins 🪙)"):format(convertedAmount or 250),
            UDim2.new(1, -20, 0, 22), UDim2.new(0, 10, 0, 156), Color3.fromRGB(255, 200, 60), 12)
    else
        label(modal, "Rarity", (reward.Rarity or "Exclusive") .. " Reward Added to Inventory!",
            UDim2.new(1, -20, 0, 22), UDim2.new(0, 10, 0, 156), THEME.Green, 12)
    end

    local claimBtn = Instance.new("TextButton")
    claimBtn.Name = "ClaimRewardBtn"
    claimBtn.Size = UDim2.new(0, 200, 0, 46)
    claimBtn.Position = UDim2.new(0.5, -100, 1, -66)
    claimBtn.Text = "AWESOME! ✨"
    claimBtn.TextColor3 = THEME.BG
    claimBtn.TextSize = 16
    claimBtn.Font = Enum.Font.GothamBold
    claimBtn.BackgroundColor3 = THEME.Gold
    claimBtn.BorderSizePixel = 0
    claimBtn.Parent = modal
    corner(claimBtn, 12)

    claimBtn.Activated:Connect(function()
        TweenService:Create(modal, TweenInfo.new(0.2), { Size = UDim2.new(0, 0, 0, 0) }):Play()
        task.delay(0.2, function() modal:Destroy() end)
    end)

    -- Pop in animation
    modal.Size = UDim2.new(0, 100, 0, 80)
    modal.Position = UDim2.new(0.5, -50, 0.5, -40)
    TweenService:Create(modal, TweenInfo.new(0.35, Enum.EasingStyle.Back), {
        Size     = UDim2.new(0, 420, 0, 320),
        Position = UDim2.new(0.5, -210, 0.5, -160),
    }):Play()
end

-- ─── Spin Animation & Server Trigger ──────────────────────────────────────────
function SpinWheelUI.requestSpin()
    if _isSpinning then return end

    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local ok, result = pcall(function()
        return Net.invokeServer(Enums.RemoteFunction.SpinWheel)
    end)

    if not ok or not result or not result.Success then
        local errMsg = (result and result.Error) or "Could not spin. Please try again."
        warn("[SpinWheelUI] Spin failed:", errMsg)
        if _timerLabel then
            _timerLabel.Text = "⚠️ " .. errMsg
            _timerLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
        end
        return
    end

    -- Valid spin outcome received
    _isSpinning = true
    updateStatusUI()

    local winningSlotIndex = result.SlotIndex or 1
    local slots = (GameConfig.LUCKY_SPIN and GameConfig.LUCKY_SPIN.SLOTS) or {}
    local numSlots = #slots > 0 and #slots or 8
    local anglePerSlot = 360 / numSlots

    -- Calculate target rotation:
    -- Pointer is at TOP (0 deg). Slot index i starts at (i-1)*anglePerSlot.
    -- To bring slot i to TOP (0 deg), the wheel must rotate so that (i-1)*anglePerSlot aligns with 0.
    -- Angle needed = 360 - ((winningSlotIndex - 1) * anglePerSlot)
    local targetAngleOnWheel = (360 - ((winningSlotIndex - 1) * anglePerSlot)) % 360
    local fullRotations = 5 * 360  -- 5 full fast spins
    local finalRotation = fullRotations + targetAngleOnWheel

    -- Animate wheel rotation smoothly using NumberSequence / Tween
    local spinTime = 4.2
    local spinVal = Instance.new("NumberValue")
    spinVal.Value = 0

    spinVal.Changed:Connect(function(val)
        if _wheelContainer then
            _wheelContainer.Rotation = val % 360
        end
    end)

    local tween = TweenService:Create(
        spinVal,
        TweenInfo.new(spinTime, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
        { Value = finalRotation }
    )
    tween:Play()

    tween.Completed:Connect(function()
        spinVal:Destroy()
        _isSpinning = false
        _statusData.NextFreeSpinTimestamp = result.NextFreeSpinTimestamp or (os.time() + 86400)
        _statusData.CanFreeSpin = false

        updateStatusUI()

        -- Show celebratory reward popup
        showRewardCelebration(result.Reward, result.ConvertedToCoins, result.ConvertedCoinsAmount)

        -- Fire client signal for other UI systems
        SignalBus:Fire(Enums.Signal.SpinWheelCompleted, result)
    end)
end

-- ─── Fetch Status & Refresh ───────────────────────────────────────────────────
function SpinWheelUI.fetchStatus()
    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local ok, status = pcall(function()
        return Net.invokeServer(Enums.RemoteFunction.GetSpinStatus)
    end)
    if ok and status then
        _statusData = status
        updateStatusUI()
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function SpinWheelUI.init()
    if _initialized then return end
    _initialized = true
    buildScreen()

    SignalBus:Connect(Enums.Signal.OpenLuckySpinUI, function()
        SpinWheelUI.open()
    end)

    print("[SpinWheelUI] Initialized.")
end

function SpinWheelUI.open()
    buildScreen()
    if not _screenGui or not _mainPanel then return end
    SpinWheelUI.fetchStatus()
    _screenGui.Enabled = true
    TweenUtil.play(_mainPanel, "Spring", { Position = UDim2.new(0.5, -310, 0.5, -320) })
end

function SpinWheelUI.close()
    if _screenGui and not _isSpinning then
        _screenGui.Enabled = false
    end
end

return SpinWheelUI
]====]
        results['SpinWheelUI'] = 'OK'
    else
        results['SpinWheelUI'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI.ShopUI end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI end)
        if parentOk and parent then
            target = Instance.new('ModuleScript')
            target.Name = 'ShopUI'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    ShopUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Coin-based cosmetic shop browser with full categories,
             item preview modal, and purchase confirmation dialog.

    RESPONSIBILITIES:
      • Categorized browsing (Bats, Balls, FX, Emotes, Titles, Frames, Auras)
      • Item cards with Rarity badges, Price, and Description
      • Interactive item detail & preview modal
      • Secure client-to-server purchase requests with confirmation prompt
      • Quick equip/unequip for owned items

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > ShopUI
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local TweenUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local ShopUI = {}
local _initialized = false
local _screenGui: ScreenGui? = nil
local _mainFrame: Frame?     = nil
local _gridFrame: ScrollingFrame? = nil
local _selectedCategory = "All"
local _catalogData = {}

-- ─── UI Factory Helpers ───────────────────────────────────────────────────────
local GOLD  = Color3.fromRGB(255, 215, 0)
local DARK  = Color3.fromRGB(10, 14, 30)
local NAVY  = Color3.fromRGB(16, 24, 52)
local WHITE = Color3.fromRGB(240, 240, 240)
local GREY  = Color3.fromRGB(160, 165, 185)
local GREEN = Color3.fromRGB(40, 180, 80)
local RED   = Color3.fromRGB(220, 60, 60)

local function frame(parent, name, size, pos, color, alpha)
    local f = Instance.new("Frame")
    f.Name = name; f.Size = size; f.Position = pos or UDim2.new()
    f.BackgroundColor3 = color or DARK; f.BackgroundTransparency = alpha or 0
    f.BorderSizePixel = 0; f.Parent = parent; return f
end

local function label(parent, name, text, size, pos, color, fontSize, xAlign)
    local l = Instance.new("TextLabel")
    l.Name = name; l.Size = size; l.Position = pos or UDim2.new()
    l.Text = text; l.TextColor3 = color or WHITE
    l.TextSize = fontSize or 14; l.Font = Enum.Font.GothamBold
    l.BackgroundTransparency = 1; l.TextXAlignment = xAlign or Enum.TextXAlignment.Center
    l.Parent = parent; return l
end

local function corner(parent, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = parent; return c
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke"); s.Color = color or GOLD; s.Thickness = thickness or 1.5; s.Parent = parent; return s
end

-- ─── Toast Notification ───────────────────────────────────────────────────────
local function showToast(message: string, isSuccess: boolean)
    if not _screenGui then return end
    local toast = frame(_screenGui, "ShopToast", UDim2.new(0, 360, 0, 48), UDim2.new(0.5, -180, 0, 20),
        isSuccess and GREEN or RED, 0)
    corner(toast, 12)
    stroke(toast, WHITE, 1.5)
    label(toast, "ToastText", message, UDim2.new(1, -20, 1, 0), UDim2.new(0, 10, 0, 0), WHITE, 13)

    task.delay(2.5, function()
        if toast and toast.Parent then
            TweenService:Create(toast, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
            task.delay(0.3, function() toast:Destroy() end)
        end
    end)
end

-- ─── Confirmation Modal ───────────────────────────────────────────────────────
local function showPurchaseConfirmation(item: table, onConfirm: () -> ())
    if not _screenGui then return end

    local modal = frame(_screenGui, "ConfirmModal", UDim2.new(0, 400, 0, 240), UDim2.new(0.5, -200, 0.5, -120), DARK, 0)
    corner(modal, 16)
    stroke(modal, GOLD, 2.5)

    label(modal, "Title", "CONFIRM PURCHASE", UDim2.new(1, 0, 0, 36), UDim2.new(0, 0, 0, 14), GOLD, 18)
    label(modal, "ItemName", item.Icon .. "  " .. item.Name, UDim2.new(1, -20, 0, 28), UDim2.new(0, 10, 0, 56), WHITE, 16)
    label(modal, "Question", ("Purchase this item for %d Coins?"):format(item.Price), UDim2.new(1, -20, 0, 24), UDim2.new(0, 10, 0, 92), GREY, 13)

    -- Confirm Button
    local buyBtn = Instance.new("TextButton")
    buyBtn.Name = "ConfirmBuyBtn"
    buyBtn.Size = UDim2.new(0, 150, 0, 42)
    buyBtn.Position = UDim2.new(0.5, -160, 1, -60)
    buyBtn.Text = "BUY 🪙"
    buyBtn.TextColor3 = DARK
    buyBtn.TextSize = 15
    buyBtn.Font = Enum.Font.GothamBold
    buyBtn.BackgroundColor3 = GOLD
    buyBtn.BorderSizePixel = 0
    buyBtn.Parent = modal
    corner(buyBtn, 10)

    buyBtn.Activated:Connect(function()
        modal:Destroy()
        onConfirm()
    end)

    -- Cancel Button
    local cancelBtn = Instance.new("TextButton")
    cancelBtn.Name = "CancelBuyBtn"
    cancelBtn.Size = UDim2.new(0, 150, 0, 42)
    cancelBtn.Position = UDim2.new(0.5, 10, 1, -60)
    cancelBtn.Text = "CANCEL"
    cancelBtn.TextColor3 = WHITE
    cancelBtn.TextSize = 15
    cancelBtn.Font = Enum.Font.GothamBold
    cancelBtn.BackgroundColor3 = Color3.fromRGB(50, 55, 80)
    cancelBtn.BorderSizePixel = 0
    cancelBtn.Parent = modal
    corner(cancelBtn, 10)

    cancelBtn.Activated:Connect(function()
        modal:Destroy()
    end)

    -- Pop in
    modal.Size = UDim2.new(0, 80, 0, 50)
    modal.Position = UDim2.new(0.5, -40, 0.5, -25)
    TweenService:Create(modal, TweenInfo.new(0.25, Enum.EasingStyle.Back), {
        Size = UDim2.new(0, 400, 0, 240),
        Position = UDim2.new(0.5, -200, 0.5, -120),
    }):Play()
end

-- ─── Item Detail & Preview Modal ──────────────────────────────────────────────
local function showItemDetailModal(item: table)
    if not _screenGui then return end

    local rarityConfig = (GameConfig.PROGRESSION and GameConfig.PROGRESSION.RARITY_CONFIG) or {}
    local rInfo = rarityConfig[item.Rarity] or { Color = GOLD }

    local detail = frame(_screenGui, "ItemDetailModal", UDim2.new(0, 460, 0, 360), UDim2.new(0.5, -230, 0.5, -180), DARK, 0)
    corner(detail, 18)
    stroke(detail, rInfo.Color, 2)

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 34, 0, 34)
    closeBtn.Position = UDim2.new(1, -42, 0, 10)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = GOLD
    closeBtn.TextSize = 18
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = detail
    corner(closeBtn, 10)
    closeBtn.Activated:Connect(function() detail:Destroy() end)

    -- Icon & Header
    label(detail, "Icon", item.Icon or "📦", UDim2.new(1, 0, 0, 55), UDim2.new(0, 0, 0, 20), WHITE, 48)
    label(detail, "Name", item.Name, UDim2.new(1, -40, 0, 26), UDim2.new(0, 20, 0, 80), WHITE, 18)
    label(detail, "Rarity", (item.Rarity or "Common") .. " · " .. (item.Category or "Cosmetic"),
        UDim2.new(1, -40, 0, 20), UDim2.new(0, 20, 0, 108), rInfo.Color, 13)

    -- Description Box
    local descBox = frame(detail, "DescBox", UDim2.new(1, -40, 0, 70), UDim2.new(0, 20, 0, 138), NAVY, 0.4)
    corner(descBox, 10)
    local descLbl = label(descBox, "Desc", item.Description or "Exclusive cricket cosmetic.",
        UDim2.new(1, -16, 1, -16), UDim2.new(0, 8, 0, 8), GREY, 12, Enum.TextXAlignment.Center)
    descLbl.TextWrapped = true

    -- Action Buttons (Preview, Buy, or Equip)
    local actionY = 225

    -- Preview Button
    local prevBtn = Instance.new("TextButton")
    prevBtn.Name = "PreviewBtn"
    prevBtn.Size = UDim2.new(0, 190, 0, 44)
    prevBtn.Position = UDim2.new(0, 20, 0, actionY)
    prevBtn.Text = "PREVIEW 👁️"
    prevBtn.TextColor3 = WHITE
    prevBtn.TextSize = 14
    prevBtn.Font = Enum.Font.GothamBold
    prevBtn.BackgroundColor3 = Color3.fromRGB(40, 60, 110)
    prevBtn.BorderSizePixel = 0
    prevBtn.Parent = detail
    corner(prevBtn, 10)

    prevBtn.Activated:Connect(function()
        showToast("Previewing " .. item.Name .. " (" .. item.Category .. ")", true)
        SignalBus:Fire("PreviewCosmetic", item)
    end)

    -- Right Action Button (Buy / Equip / Equipped)
    local mainActionBtn = Instance.new("TextButton")
    mainActionBtn.Size = UDim2.new(0, 210, 0, 44)
    mainActionBtn.Position = UDim2.new(1, -230, 0, actionY)
    mainActionBtn.Font = Enum.Font.GothamBold
    mainActionBtn.TextSize = 14
    mainActionBtn.BorderSizePixel = 0
    mainActionBtn.Parent = detail
    corner(mainActionBtn, 10)

    if item.Owned then
        if item.Equipped then
            mainActionBtn.Text = "EQUIPPED ✓"
            mainActionBtn.TextColor3 = DARK
            mainActionBtn.BackgroundColor3 = GOLD

            mainActionBtn.Activated:Connect(function()
                local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                Net.fireServer(Enums.RemoteEvent.UnequipItem, { Category = item.Category })
                detail:Destroy()
                task.delay(0.4, ShopUI.fetchAndRefresh)
            end)
        else
            mainActionBtn.Text = "EQUIP"
            mainActionBtn.TextColor3 = WHITE
            mainActionBtn.BackgroundColor3 = GREEN

            mainActionBtn.Activated:Connect(function()
                local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                Net.fireServer(Enums.RemoteEvent.EquipItem, { ItemId = item.Id })
                detail:Destroy()
                task.delay(0.4, ShopUI.fetchAndRefresh)
            end)
        end
    else
        mainActionBtn.Text = "BUY: 🪙 " .. tostring(item.Price)
        mainActionBtn.TextColor3 = DARK
        mainActionBtn.BackgroundColor3 = item.CanAfford and GOLD or Color3.fromRGB(120, 100, 40)

        mainActionBtn.Activated:Connect(function()
            if item.CanAfford then
                showPurchaseConfirmation(item, function()
                    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                    Net.fireServer(Enums.RemoteEvent.PurchaseItem, { ItemId = item.Id })
                    detail:Destroy()
                    task.delay(0.5, ShopUI.fetchAndRefresh)
                end)
            else
                TweenUtil.shake(mainActionBtn, 6)
                showToast("Not enough Coins for this item!", false)
            end
        end)
    end

    -- Pop in
    detail.Size = UDim2.new(0, 100, 0, 80)
    detail.Position = UDim2.new(0.5, -50, 0.5, -40)
    TweenService:Create(detail, TweenInfo.new(0.28, Enum.EasingStyle.Back), {
        Size = UDim2.new(0, 460, 0, 360),
        Position = UDim2.new(0.5, -230, 0.5, -180),
    }):Play()
end

-- ─── Build Screen ─────────────────────────────────────────────────────────────
local function buildScreen()
    if _screenGui then return end

    _screenGui = Instance.new("ScreenGui")
    _screenGui.Name = "ShopGui"
    _screenGui.ResetOnSpawn = false
    _screenGui.DisplayOrder = 20
    _screenGui.Enabled = false
    _screenGui.Parent = PlayerGui

    -- Backdrop
    local backdrop = frame(_screenGui, "Backdrop", UDim2.new(1, 0, 1, 0), UDim2.new(), Color3.new(0,0,0), 0.55)
    backdrop.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            ShopUI.close()
        end
    end)

    -- Main Container
    local main = frame(_screenGui, "MainFrame", UDim2.new(0, 760, 0, 540), UDim2.new(0.5, -380, 0.5, -270), DARK, 0.05)
    corner(main, 18)
    stroke(main, GOLD, 2)
    _mainFrame = main

    -- Header
    label(main, "Title", "🛒  COSMETIC COIN SHOP", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 10), GOLD, 22)

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 36, 0, 36)
    closeBtn.Position = UDim2.new(1, -46, 0, 12)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = GOLD
    closeBtn.TextSize = 20
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(30, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = main
    corner(closeBtn, 18)
    closeBtn.Activated:Connect(function() ShopUI.close() end)

    -- Category Tab Bar (All 8 Categories)
    local tabs = frame(main, "TabBar", UDim2.new(1, -32, 0, 38), UDim2.new(0, 16, 0, 56), NAVY, 0.3)
    corner(tabs, 8)

    local categories = { "All", "CricketBat", "BallSkin", "Celebration", "Emote", "Title", "Nameplate", "LobbyEffect" }
    local catNames   = { "All", "Bats 🏏", "Balls 🔴", "FX 🎆", "Emotes 🤸", "Titles 👑", "Frames 🖼️", "Auras ✨" }
    local tabW = 1 / #categories

    for i, cat in ipairs(categories) do
        local btn = Instance.new("TextButton")
        btn.Name = "Tab_" .. cat
        btn.Size = UDim2.new(tabW, -4, 1, -4)
        btn.Position = UDim2.new((i - 1) * tabW, 2, 0, 2)
        btn.Text = catNames[i]
        btn.TextColor3 = (_selectedCategory == cat) and GOLD or WHITE
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.BackgroundColor3 = (_selectedCategory == cat) and Color3.fromRGB(40, 50, 90) or Color3.fromRGB(20, 26, 50)
        btn.BorderSizePixel = 0
        btn.Parent = tabs
        corner(btn, 6)

        btn.Activated:Connect(function()
            _selectedCategory = cat
            ShopUI.refreshGrid()
        end)
    end

    -- Item Scrolling Grid
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "ItemGrid"
    scroll.Size = UDim2.new(1, -32, 0, 410)
    scroll.Position = UDim2.new(0, 16, 0, 104)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 6
    scroll.ScrollBarImageColor3 = GOLD
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.Parent = main
    _gridFrame = scroll

    local layout = Instance.new("UIGridLayout")
    layout.CellSize = UDim2.new(0, 226, 0, 192)
    layout.CellPadding = UDim2.new(0, 12, 0, 12)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll
end

-- ─── Refresh Grid ─────────────────────────────────────────────────────────────
function ShopUI.refreshGrid()
    if not _gridFrame then return end
    _gridFrame:ClearAllChildren()

    local layout = Instance.new("UIGridLayout")
    layout.CellSize = UDim2.new(0, 226, 0, 192)
    layout.CellPadding = UDim2.new(0, 12, 0, 12)
    layout.Parent = _gridFrame

    local rarityConfig = (GameConfig.PROGRESSION and GameConfig.PROGRESSION.RARITY_CONFIG) or {}

    local count = 0
    for _, item in ipairs(_catalogData) do
        if _selectedCategory == "All" or item.Category == _selectedCategory then
            count += 1
            local rInfo = rarityConfig[item.Rarity] or { Color = GOLD }

            local card = frame(_gridFrame, "ItemCard_" .. item.Id, UDim2.new(), UDim2.new(), NAVY, 0.2)
            corner(card, 12)
            stroke(card, rInfo.Color, 1.5)

            -- Clickable card area opens Item Detail Modal
            local cardBtn = Instance.new("TextButton")
            cardBtn.Size = UDim2.new(1, 0, 1, -44)
            cardBtn.BackgroundTransparency = 1
            cardBtn.Text = ""
            cardBtn.Parent = card
            cardBtn.Activated:Connect(function()
                showItemDetailModal(item)
            end)

            -- Icon / Rarity Header
            label(card, "Icon", item.Icon or "📦", UDim2.new(1, 0, 0, 42), UDim2.new(0, 0, 0, 8), WHITE, 32)
            label(card, "Name", item.Name, UDim2.new(1, -12, 0, 20), UDim2.new(0, 6, 0, 52), WHITE, 14)
            label(card, "Rarity", item.Rarity .. " · " .. item.Category, UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, 74), rInfo.Color, 11)
            local descLbl = label(card, "Desc", item.Description or "", UDim2.new(1, -16, 0, 32), UDim2.new(0, 8, 0, 94), GREY, 10)
            descLbl.TextWrapped = true

            -- Action Button (Buy / Owned)
            local buyBtn = Instance.new("TextButton")
            buyBtn.Name = "BuyBtn"
            buyBtn.Size = UDim2.new(1, -20, 0, 32)
            buyBtn.Position = UDim2.new(0, 10, 1, -38)
            buyBtn.Font = Enum.Font.GothamBold
            buyBtn.TextSize = 13
            buyBtn.BorderSizePixel = 0
            buyBtn.Parent = card
            corner(buyBtn, 8)

            if item.Owned then
                buyBtn.Text = item.Equipped and "EQUIPPED ✓" or "OWNED (EQUIP)"
                buyBtn.TextColor3 = item.Equipped and DARK or WHITE
                buyBtn.BackgroundColor3 = item.Equipped and GOLD or Color3.fromRGB(40, 50, 70)

                buyBtn.Activated:Connect(function()
                    showItemDetailModal(item)
                end)
            else
                buyBtn.Text = "🪙 " .. tostring(item.Price)
                buyBtn.TextColor3 = DARK
                buyBtn.BackgroundColor3 = item.CanAfford and GOLD or Color3.fromRGB(120, 100, 40)

                buyBtn.Activated:Connect(function()
                    if item.CanAfford then
                        showPurchaseConfirmation(item, function()
                            local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                            Net.fireServer(Enums.RemoteEvent.PurchaseItem, { ItemId = item.Id })
                            task.delay(0.5, ShopUI.fetchAndRefresh)
                        end)
                    else
                        TweenUtil.shake(buyBtn, 6)
                        showToast("Not enough Coins!", false)
                    end
                end)
            end
        end
    end

    local rows = math.ceil(count / 3)
    _gridFrame.CanvasSize = UDim2.new(0, 0, 0, rows * 204 + 20)
end

function ShopUI.fetchAndRefresh()
    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local ok, catalog = pcall(function()
        return Net.invokeServer(Enums.RemoteFunction.GetShopCatalog)
    end)
    if ok and catalog then
        _catalogData = catalog
        ShopUI.refreshGrid()
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function ShopUI.init()
    if _initialized then return end
    _initialized = true
    buildScreen()

    SignalBus:Connect(Enums.Signal.OpenShopUI, function()
        ShopUI.open()
    end)

    print("[ShopUI] Initialized.")
end

function ShopUI.open()
    buildScreen()
    if not _screenGui or not _mainFrame then return end
    ShopUI.fetchAndRefresh()
    _screenGui.Enabled = true
    TweenUtil.play(_mainFrame, "Spring", { Position = UDim2.new(0.5, -380, 0.5, -270) })
end

function ShopUI.close()
    if _screenGui then _screenGui.Enabled = false end
end

return ShopUI
]====]
        results['ShopUI'] = 'OK'
    else
        results['ShopUI'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI.RobuxShopUI end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI end)
        if parentOk and parent then
            target = Instance.new('ModuleScript')
            target.Name = 'RobuxShopUI'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    RobuxShopUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Client-side Premium Robux shop storefront.

    TABS:
      1. Featured          — Hero bundle & top deals
      2. Bundles           — Multi-item value packages with contents breakdown
      3. Premium Cosmetics — Exclusive Robux items (show OWNED badge & preview)
      4. Gamepasses        — Permanent perks (VIP, Coin Boost, XP Boost)
      5. Coin Bundles      — Repeatable Robux → Coins purchases

    FLOW:
      • Panel opens via SignalBus: Signal.OpenRobuxShopUI
      • On open, invokes GetRobuxCatalog RemoteFunction for live data
      • Purchase button fires PromptRobuxPurchase → server prompts MarketplaceService
      • Listens to RobuxPurchaseResult for success/failure toast
      • Listens to VIPStatusUpdate for live VIP badge refresh

    ANTI-EXPLOIT NOTE:
      Clients NEVER grant themselves items. All purchases are server-authoritative.

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > RobuxShopUI
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))

local NetworkManager = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))
local SignalBus      = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local RobuxShopUI = {}

-- ─── Constants ────────────────────────────────────────────────────────────────

local RARITY_COLORS = {
    Common    = Color3.fromRGB(180, 180, 180),
    Rare      = Color3.fromRGB(60,  160, 255),
    Epic      = Color3.fromRGB(170,  60, 255),
    Legendary = Color3.fromRGB(255, 180,   0),
    Mythic    = Color3.fromRGB(255,  50, 100),
    Limited   = Color3.fromRGB(  0, 230, 200),
}

local THEME = {
    BG         = Color3.fromRGB( 12,  12,  22),
    Panel      = Color3.fromRGB( 20,  20,  38),
    Card       = Color3.fromRGB( 28,  28,  50),
    CardHover  = Color3.fromRGB( 36,  36,  64),
    Gold       = Color3.fromRGB(255, 215,   0),
    Robux      = Color3.fromRGB(  0, 200,  80),  -- Robux green accent
    Text       = Color3.fromRGB(240, 240, 255),
    Muted      = Color3.fromRGB(140, 140, 170),
    TabActive  = Color3.fromRGB( 40,  40,  75),
    TabInactive= Color3.fromRGB( 20,  20,  40),
    Border     = Color3.fromRGB( 50,  50,  90),
    Accent     = Color3.fromRGB( 80, 160, 255),
    VIP        = Color3.fromRGB(255, 215,   0),
}

local TWEEN_INFO = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

-- ─── State ────────────────────────────────────────────────────────────────────

local _screenGui: ScreenGui? = nil
local _activeTab = "Featured"  -- "Featured" | "Bundles" | "PremiumCosmetics" | "Gamepasses" | "CoinBundles"
local _catalog: table = { CoinBundles = {}, RobuxCosmetics = {}, Gamepasses = {}, Bundles = {} }
local _vipStatus: table = { IsVIP = false, HasCoinBoost = false, HasXPBoost = false }

-- ─── Build UI Helpers ─────────────────────────────────────────────────────────

local function make(className: string, props: table, parent: Instance?): Instance
    local inst = Instance.new(className)
    for k, v in pairs(props) do
        inst[k] = v
    end
    if parent then inst.Parent = parent end
    return inst
end

local function makePadding(parent: Instance, px: number)
    make("UIPadding", {
        PaddingTop    = UDim.new(0, px),
        PaddingBottom = UDim.new(0, px),
        PaddingLeft   = UDim.new(0, px),
        PaddingRight  = UDim.new(0, px),
    }, parent)
end

local function makeCorner(parent: Instance, r: number)
    make("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
end

local function makeStroke(parent: Instance, color: Color3, thickness: number)
    make("UIStroke", { Color = color, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end

local function tweenBgColor(frame: GuiObject, target: Color3)
    TweenService:Create(frame, TWEEN_INFO, { BackgroundColor3 = target }):Play()
end

-- ─── Card Builders ────────────────────────────────────────────────────────────

-- Coin Bundle card
local function buildCoinBundleCard(bundle: table, parent: Frame, index: number)
    local card = make("Frame", {
        Size             = UDim2.new(1, 0, 0, 88),
        BackgroundColor3 = THEME.Card,
        Name             = "BundleCard_" .. index,
    }, parent) :: Frame
    makeCorner(card, 12)
    makeStroke(card, THEME.Border, 1)

    local accent = make("Frame", {
        Size             = UDim2.new(0, 5, 1, -12),
        Position         = UDim2.new(0, 0, 0, 6),
        BackgroundColor3 = THEME.Gold,
    }, card) :: Frame
    makeCorner(accent, 4)

    make("TextLabel", {
        Size             = UDim2.new(0, 50, 1, 0),
        Position         = UDim2.new(0, 14, 0, 0),
        BackgroundTransparency = 1,
        Text             = "🪙",
        TextScaled       = true,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Gold,
    }, card)

    make("TextLabel", {
        Size             = UDim2.new(0.5, 0, 0, 26),
        Position         = UDim2.new(0, 72, 0, 16),
        BackgroundTransparency = 1,
        Text             = bundle.Name,
        TextSize         = 15,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Text,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    make("TextLabel", {
        Size             = UDim2.new(0.5, 0, 0, 20),
        Position         = UDim2.new(0, 72, 0, 42),
        BackgroundTransparency = 1,
        Text             = bundle.Label or "",
        TextSize         = 12,
        Font             = Enum.Font.Gotham,
        TextColor3       = THEME.Gold,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    local btn = make("TextButton", {
        Size             = UDim2.new(0, 115, 0, 38),
        Position         = UDim2.new(1, -125, 0.5, -19),
        BackgroundColor3 = THEME.Robux,
        Text             = (bundle.RobuxLabel or "R$??"),
        TextSize         = 14,
        Font             = Enum.Font.GothamBold,
        TextColor3       = Color3.new(1,1,1),
        Name             = "BuyBtn",
    }, card) :: TextButton
    makeCorner(btn, 8)

    btn.Activated:Connect(function()
        local promptRE = NetworkManager.getEvent(Enums.RemoteEvent.PromptRobuxPurchase)
        if promptRE then
            promptRE:FireServer({ Type = "CoinBundle", Index = index })
        end
    end)
end

-- Premium Bundle card
local function buildBundleCard(bundle: table, parent: Frame)
    local card = make("Frame", {
        Size             = UDim2.new(1, 0, 0, 140),
        BackgroundColor3 = THEME.Card,
        Name             = "BundleCard_" .. (bundle.BundleId or "?"),
    }, parent) :: Frame
    makeCorner(card, 14)
    makeStroke(card, bundle.AllOwned and Color3.fromRGB(0, 200, 100) or THEME.Gold, bundle.AllOwned and 1.5 or 2)

    local accent = make("Frame", {
        Size             = UDim2.new(0, 6, 1, -14),
        Position         = UDim2.new(0, 0, 0, 7),
        BackgroundColor3 = THEME.Gold,
    }, card)
    makeCorner(accent, 4)

    -- Icon
    make("TextLabel", {
        Size             = UDim2.new(0, 56, 0, 56),
        Position         = UDim2.new(0, 14, 0, 14),
        BackgroundTransparency = 1,
        Text             = bundle.Icon or "🏆",
        TextScaled       = true,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Gold,
    }, card)

    -- Bundle Name & Value Tag
    make("TextLabel", {
        Size             = UDim2.new(0.55, 0, 0, 24),
        Position         = UDim2.new(0, 78, 0, 12),
        BackgroundTransparency = 1,
        Text             = bundle.Name,
        TextSize         = 16,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Text,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    make("TextLabel", {
        Size             = UDim2.new(0.55, 0, 0, 18),
        Position         = UDim2.new(0, 78, 0, 36),
        BackgroundTransparency = 1,
        Text             = ("✨ %s  ·  %s"):format(bundle.ValueLabel or "High Value", bundle.Description or ""),
        TextSize         = 11,
        Font             = Enum.Font.Gotham,
        TextColor3       = THEME.Gold,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    -- Included items preview pills
    local pills = make("Frame", {
        Size             = UDim2.new(1, -220, 0, 50),
        Position         = UDim2.new(0, 78, 0, 60),
        BackgroundTransparency = 1,
    }, card)

    local pillLayout = make("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding       = UDim.new(0, 6),
    }, pills)

    for _, it in ipairs(bundle.Items or {}) do
        local pill = make("Frame", {
            Size             = UDim2.new(0, 105, 0, 44),
            BackgroundColor3 = Color3.fromRGB(20, 20, 40),
        }, pills)
        makeCorner(pill, 6)
        makeStroke(pill, it.Owned and Color3.fromRGB(0, 200, 100) or THEME.Border, 1)

        make("TextLabel", {
            Size             = UDim2.new(1, 0, 0, 22),
            Position         = UDim2.new(0, 0, 0, 2),
            BackgroundTransparency = 1,
            Text             = (it.Icon or "🎁") .. " " .. it.Name,
            TextSize         = 9,
            Font             = Enum.Font.GothamBold,
            TextColor3       = it.Owned and Color3.fromRGB(150, 255, 180) or THEME.Text,
        }, pill)

        make("TextLabel", {
            Size             = UDim2.new(1, 0, 0, 16),
            Position         = UDim2.new(0, 0, 0, 22),
            BackgroundTransparency = 1,
            Text             = it.Owned and "✓ OWNED" or it.Category,
            TextSize         = 8,
            Font             = Enum.Font.Gotham,
            TextColor3       = it.Owned and Color3.fromRGB(0, 200, 100) or THEME.Muted,
        }, pill)
    end

    -- Right Action Button
    if bundle.AllOwned then
        local badge = make("Frame", {
            Size             = UDim2.new(0, 120, 0, 40),
            Position         = UDim2.new(1, -134, 0.5, -20),
            BackgroundColor3 = Color3.fromRGB(0, 180, 80),
        }, card) :: Frame
        makeCorner(badge, 8)
        make("TextLabel", {
            Size             = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text             = "✓ ALL OWNED",
            TextSize         = 13,
            Font             = Enum.Font.GothamBold,
            TextColor3       = Color3.new(1,1,1),
        }, badge)
    else
        local buyBtn = make("TextButton", {
            Size             = UDim2.new(0, 120, 0, 42),
            Position         = UDim2.new(1, -134, 0.5, -21),
            BackgroundColor3 = THEME.Robux,
            Text             = "GET: " .. (bundle.RobuxLabel or "R$???"),
            TextSize         = 14,
            Font             = Enum.Font.GothamBold,
            TextColor3       = Color3.new(1,1,1),
        }, card) :: TextButton
        makeCorner(buyBtn, 8)

        buyBtn.Activated:Connect(function()
            local promptRE = NetworkManager.getEvent(Enums.RemoteEvent.PromptRobuxPurchase)
            if promptRE then
                promptRE:FireServer({ Type = "Bundle", BundleId = bundle.BundleId })
            end
        end)
    end
end

-- Robux Cosmetic card
local function buildCosmeticCard(cosmetic: table, parent: Frame)
    local rarityColor = RARITY_COLORS[cosmetic.Rarity] or THEME.Text
    local isOwned = cosmetic.Owned == true

    local card = make("Frame", {
        Size             = UDim2.new(1, 0, 0, 96),
        BackgroundColor3 = THEME.Card,
        Name             = "CosmeticCard_" .. (cosmetic.ItemId or "?"),
    }, parent) :: Frame
    makeCorner(card, 12)
    makeStroke(card, isOwned and Color3.fromRGB(0, 200, 100) or THEME.Border, isOwned and 2 or 1)

    local accent = make("Frame", {
        Size             = UDim2.new(0, 5, 1, -12),
        Position         = UDim2.new(0, 0, 0, 6),
        BackgroundColor3 = rarityColor,
    }, card)
    makeCorner(accent, 4)

    -- Icon
    make("TextLabel", {
        Size             = UDim2.new(0, 55, 0.9, 0),
        Position         = UDim2.new(0, 12, 0.05, 0),
        BackgroundTransparency = 1,
        Text             = cosmetic.Icon or "?",
        TextScaled       = true,
        Font             = Enum.Font.GothamBold,
        TextColor3       = rarityColor,
    }, card)

    -- Name
    make("TextLabel", {
        Size             = UDim2.new(0.52, 0, 0, 22),
        Position         = UDim2.new(0, 74, 0, 12),
        BackgroundTransparency = 1,
        Text             = cosmetic.Name or "?",
        TextSize         = 14,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Text,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    -- Rarity label
    make("TextLabel", {
        Size             = UDim2.new(0.52, 0, 0, 18),
        Position         = UDim2.new(0, 74, 0, 36),
        BackgroundTransparency = 1,
        Text             = (cosmetic.Rarity or "") .. " · " .. (cosmetic.Category or ""),
        TextSize         = 11,
        Font             = Enum.Font.Gotham,
        TextColor3       = rarityColor,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    -- Description
    make("TextLabel", {
        Size             = UDim2.new(0.52, 0, 0, 24),
        Position         = UDim2.new(0, 74, 0, 56),
        BackgroundTransparency = 1,
        Text             = cosmetic.Description or "",
        TextSize         = 10,
        Font             = Enum.Font.Gotham,
        TextColor3       = THEME.Muted,
        TextXAlignment   = Enum.TextXAlignment.Left,
        TextWrapped      = true,
    }, card)

    -- Right side: Owned badge OR Buy & Preview buttons
    if isOwned then
        local badge = make("Frame", {
            Size             = UDim2.new(0, 100, 0, 34),
            Position         = UDim2.new(1, -112, 0.5, -17),
            BackgroundColor3 = Color3.fromRGB(0, 180, 80),
        }, card) :: Frame
        makeCorner(badge, 8)
        make("TextLabel", {
            Size             = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text             = "✓ OWNED",
            TextSize         = 13,
            Font             = Enum.Font.GothamBold,
            TextColor3       = Color3.new(1,1,1),
        }, badge)
    else
        local prevBtn = make("TextButton", {
            Size             = UDim2.new(0, 60, 0, 36),
            Position         = UDim2.new(1, -178, 0.5, -18),
            BackgroundColor3 = Color3.fromRGB(40, 50, 85),
            Text             = "👁️",
            TextSize         = 14,
            Font             = Enum.Font.GothamBold,
            TextColor3       = Color3.new(1,1,1),
        }, card) :: TextButton
        makeCorner(prevBtn, 8)
        prevBtn.Activated:Connect(function()
            SignalBus:Fire("PreviewCosmetic", cosmetic)
        end)

        local btn = make("TextButton", {
            Size             = UDim2.new(0, 100, 0, 36),
            Position         = UDim2.new(1, -112, 0.5, -18),
            BackgroundColor3 = THEME.Robux,
            Text             = "Buy 💠",
            TextSize         = 13,
            Font             = Enum.Font.GothamBold,
            TextColor3       = Color3.new(1,1,1),
        }, card) :: TextButton
        makeCorner(btn, 8)

        btn.Activated:Connect(function()
            local promptRE = NetworkManager.getEvent(Enums.RemoteEvent.PromptRobuxPurchase)
            if promptRE then
                promptRE:FireServer({ Type = "Cosmetic", ItemId = cosmetic.ItemId })
            end
        end)
    end
end

-- Gamepass card
local function buildGamepassCard(pass: table, parent: Frame)
    local isActive = pass.Active == true

    local card = make("Frame", {
        Size             = UDim2.new(1, 0, 0, 90),
        BackgroundColor3 = THEME.Card,
        Name             = "PassCard_" .. (pass.Perk or "?"),
    }, parent) :: Frame
    makeCorner(card, 12)
    makeStroke(card, isActive and THEME.VIP or THEME.Border, isActive and 2 or 1)

    local accentColor = isActive and THEME.VIP or THEME.Accent
    local accent = make("Frame", {
        Size             = UDim2.new(0, 5, 1, -12),
        Position         = UDim2.new(0, 0, 0, 6),
        BackgroundColor3 = accentColor,
    }, card)
    makeCorner(accent, 4)

    make("TextLabel", {
        Size             = UDim2.new(0, 50, 1, 0),
        Position         = UDim2.new(0, 14, 0, 0),
        BackgroundTransparency = 1,
        Text             = pass.Icon or "⭐",
        TextScaled       = true,
        Font             = Enum.Font.GothamBold,
        TextColor3       = accentColor,
    }, card)

    make("TextLabel", {
        Size             = UDim2.new(0.5, 0, 0, 24),
        Position         = UDim2.new(0, 72, 0, 14),
        BackgroundTransparency = 1,
        Text             = pass.Name or "?",
        TextSize         = 14,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Text,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    make("TextLabel", {
        Size             = UDim2.new(0.5, 0, 0, 32),
        Position         = UDim2.new(0, 72, 0, 40),
        BackgroundTransparency = 1,
        Text             = pass.Label or "",
        TextSize         = 11,
        Font             = Enum.Font.Gotham,
        TextColor3       = THEME.Muted,
        TextXAlignment   = Enum.TextXAlignment.Left,
        TextWrapped      = true,
    }, card)

    if isActive then
        local badge = make("Frame", {
            Size             = UDim2.new(0, 105, 0, 34),
            Position         = UDim2.new(1, -117, 0.5, -17),
            BackgroundColor3 = THEME.VIP,
        }, card) :: Frame
        makeCorner(badge, 8)
        make("TextLabel", {
            Size             = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text             = "✓ ACTIVE",
            TextSize         = 13,
            Font             = Enum.Font.GothamBold,
            TextColor3       = Color3.fromRGB(12, 12, 22),
        }, badge)
    else
        local btn = make("TextButton", {
            Size             = UDim2.new(0, 105, 0, 36),
            Position         = UDim2.new(1, -117, 0.5, -18),
            BackgroundColor3 = THEME.Robux,
            Text             = "Get Pass",
            TextSize         = 13,
            Font             = Enum.Font.GothamBold,
            TextColor3       = Color3.new(1,1,1),
        }, card) :: TextButton
        makeCorner(btn, 8)

        btn.Activated:Connect(function()
            local promptRE = NetworkManager.getEvent(Enums.RemoteEvent.PromptRobuxPurchase)
            if promptRE then
                promptRE:FireServer({ Type = "Gamepass", Perk = pass.Perk })
            end
        end)
    end
end

-- ─── Populate Tab Content ─────────────────────────────────────────────────────

local function clearChildren(parent: Frame, excludeNames: { string }?)
    local exclude = {}
    for _, n in ipairs(excludeNames or {}) do exclude[n] = true end
    for _, child in ipairs(parent:GetChildren()) do
        if not exclude[child.Name] then child:Destroy() end
    end
end

local function populateTab(contentFrame: ScrollingFrame, tabName: string)
    clearChildren(contentFrame, { "UIListLayout", "UIPadding" })

    if tabName == "Featured" then
        -- Show Grand Bundle top feature
        for _, b in ipairs(_catalog.Bundles or {}) do
            buildBundleCard(b, contentFrame)
        end
        -- Show first 2 cosmetics
        for i, cosmetic in ipairs(_catalog.RobuxCosmetics or {}) do
            if i <= 2 then buildCosmeticCard(cosmetic, contentFrame) end
        end

    elseif tabName == "Bundles" then
        for _, b in ipairs(_catalog.Bundles or {}) do
            buildBundleCard(b, contentFrame)
        end

    elseif tabName == "PremiumCosmetics" then
        for _, cosmetic in ipairs(_catalog.RobuxCosmetics or {}) do
            buildCosmeticCard(cosmetic, contentFrame)
        end

    elseif tabName == "Gamepasses" then
        for _, pass in ipairs(_catalog.Gamepasses or {}) do
            buildGamepassCard(pass, contentFrame)
        end

    elseif tabName == "CoinBundles" then
        for i, bundle in ipairs(_catalog.CoinBundles or {}) do
            buildCoinBundleCard(bundle, contentFrame, i)
        end
    end
end

-- ─── Tab Switching ────────────────────────────────────────────────────────────

local _tabButtons: { [string]: TextButton } = {}
local _contentFrame: ScrollingFrame? = nil

local function switchTab(tabName: string)
    _activeTab = tabName
    for name, btn in pairs(_tabButtons) do
        btn.BackgroundColor3 = (name == tabName) and THEME.TabActive or THEME.TabInactive
    end
    if _contentFrame then
        populateTab(_contentFrame, tabName)
    end
end

-- ─── ScreenGui Construction ───────────────────────────────────────────────────

local function buildScreenGui(): ScreenGui
    local sg = Instance.new("ScreenGui")
    sg.Name                  = "RobuxShopUI"
    sg.ResetOnSpawn          = false
    sg.ZIndexBehavior        = Enum.ZIndexBehavior.Sibling
    sg.IgnoreGuiInset        = true
    sg.Enabled               = false
    sg.Parent                = PlayerGui

    -- Dim background
    local dim = make("Frame", {
        Size             = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.5,
        Name             = "Dim",
        ZIndex           = 1,
    }, sg)

    local dimBtn = make("TextButton", {
        Size             = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text             = "",
        ZIndex           = 1,
        Name             = "DimButton",
    }, dim)
    dimBtn.Activated:Connect(function() RobuxShopUI.close() end)

    -- Main panel
    local panel = make("Frame", {
        Size             = UDim2.new(0, 740, 0, 580),
        Position         = UDim2.new(0.5, -370, 0.5, -290),
        BackgroundColor3 = THEME.Panel,
        Name             = "Panel",
        ZIndex           = 2,
    }, sg) :: Frame
    makeCorner(panel, 18)
    makeStroke(panel, THEME.Border, 1.5)

    -- Header
    local header = make("Frame", {
        Size             = UDim2.new(1, 0, 0, 56),
        BackgroundColor3 = THEME.BG,
        Name             = "Header",
    }, panel) :: Frame
    makeCorner(header, 18)

    make("TextLabel", {
        Size             = UDim2.new(1, -120, 1, 0),
        Position         = UDim2.new(0, 20, 0, 0),
        BackgroundTransparency = 1,
        Text             = "💎  PREMIUM ROBUX STORE",
        TextSize         = 20,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Gold,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, header)

    local closeBtn = make("TextButton", {
        Size             = UDim2.new(0, 38, 0, 38),
        Position         = UDim2.new(1, -48, 0.5, -19),
        BackgroundColor3 = Color3.fromRGB(60, 30, 30),
        Text             = "✕",
        TextSize         = 18,
        Font             = Enum.Font.GothamBold,
        TextColor3       = Color3.fromRGB(255, 100, 100),
        Name             = "CloseBtn",
    }, header) :: TextButton
    makeCorner(closeBtn, 10)
    closeBtn.Activated:Connect(function() RobuxShopUI.close() end)

    -- Tab Bar (5 Tabs)
    local tabBar = make("Frame", {
        Size             = UDim2.new(1, -32, 0, 38),
        Position         = UDim2.new(0, 16, 0, 58),
        BackgroundTransparency = 1,
        Name             = "TabBar",
    }, panel) :: Frame

    local tabLayout = make("UIListLayout", {
        FillDirection  = Enum.FillDirection.Horizontal,
        SortOrder      = Enum.SortOrder.LayoutOrder,
        Padding        = UDim.new(0, 6),
    }, tabBar)

    local TABS = {
        { Id = "Featured",         Label = "🔥  Featured",          Order = 1 },
        { Id = "Bundles",          Label = "🏆  Bundles",           Order = 2 },
        { Id = "PremiumCosmetics", Label = "💠  Cosmetics",         Order = 3 },
        { Id = "Gamepasses",       Label = "👑  Gamepasses",        Order = 4 },
        { Id = "CoinBundles",      Label = "🪙  Coins",             Order = 5 },
    }

    for _, tab in ipairs(TABS) do
        local btn = make("TextButton", {
            Size             = UDim2.new(0.2, -5, 1, 0),
            BackgroundColor3 = tab.Id == _activeTab and THEME.TabActive or THEME.TabInactive,
            Text             = tab.Label,
            TextSize         = 12,
            Font             = Enum.Font.GothamBold,
            TextColor3       = THEME.Text,
            Name             = "Tab_" .. tab.Id,
            LayoutOrder      = tab.Order,
        }, tabBar) :: TextButton
        makeCorner(btn, 8)
        makeStroke(btn, THEME.Border, 1)
        _tabButtons[tab.Id] = btn

        btn.Activated:Connect(function() switchTab(tab.Id) end)
    end

    -- Scrollable content area
    local scrollFrame = make("ScrollingFrame", {
        Size                  = UDim2.new(1, -32, 1, -114),
        Position              = UDim2.new(0, 16, 0, 106),
        BackgroundTransparency= 1,
        ScrollBarThickness    = 5,
        ScrollBarImageColor3  = THEME.Gold,
        CanvasSize            = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize   = Enum.AutomaticSize.Y,
        Name                  = "ContentFrame",
    }, panel) :: ScrollingFrame

    local listLayout = make("UIListLayout", {
        SortOrder   = Enum.SortOrder.LayoutOrder,
        Padding     = UDim.new(0, 8),
        FillDirection = Enum.FillDirection.Vertical,
    }, scrollFrame)
    makePadding(scrollFrame, 6)

    _contentFrame = scrollFrame

    return sg
end

-- ─── Toast Notification ───────────────────────────────────────────────────────

local function showToast(message: string, success: boolean)
    local sg = _screenGui
    if not sg then return end

    local toastColor = success and Color3.fromRGB(0, 180, 80) or Color3.fromRGB(220, 60, 60)

    local toast = make("Frame", {
        Size             = UDim2.new(0, 360, 0, 50),
        Position         = UDim2.new(0.5, -180, 0, -60),
        BackgroundColor3 = toastColor,
        Name             = "Toast",
        ZIndex           = 10,
    }, sg) :: Frame
    makeCorner(toast, 12)
    make("TextLabel", {
        Size             = UDim2.new(1, -20, 1, 0),
        Position         = UDim2.new(0, 10, 0, 0),
        BackgroundTransparency = 1,
        Text             = message,
        TextSize         = 13,
        Font             = Enum.Font.GothamBold,
        TextColor3       = Color3.new(1,1,1),
        TextWrapped      = true,
        ZIndex           = 11,
    }, toast)

    TweenService:Create(toast, TweenInfo.new(0.3, Enum.EasingStyle.Back), {
        Position = UDim2.new(0.5, -180, 0, 20)
    }):Play()

    task.delay(3, function()
        if toast.Parent then
            TweenService:Create(toast, TweenInfo.new(0.25), {
                Position = UDim2.new(0.5, -180, 0, -60)
            }):Play()
            task.delay(0.3, function() toast:Destroy() end)
        end
    end)
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function RobuxShopUI.open()
    if not _screenGui then
        _screenGui = buildScreenGui()
    end
    _screenGui.Enabled = true

    task.spawn(function()
        local catalogRF = NetworkManager.getFunction(Enums.RemoteFunction.GetRobuxCatalog)
        if catalogRF then
            local ok, result = pcall(function()
                return catalogRF:InvokeServer()
            end)
            if ok and type(result) == "table" then
                _catalog = result
            end
        end
        if _contentFrame then
            populateTab(_contentFrame, _activeTab)
        end
    end)
end

function RobuxShopUI.close()
    if _screenGui then
        _screenGui.Enabled = false
    end
end

function RobuxShopUI.init()
    SignalBus:Connect(Enums.Signal.OpenRobuxShopUI, function()
        RobuxShopUI.open()
    end)

    local resultRE = NetworkManager.getEvent(Enums.RemoteEvent.RobuxPurchaseResult)
    if resultRE then
        resultRE.OnClientEvent:Connect(function(data: table)
            if type(data) == "table" then
                showToast(
                    data.Message or (data.Success and "Purchase successful! 🎉" or "Purchase failed."),
                    data.Success == true
                )
                if _screenGui and _screenGui.Enabled then
                    task.spawn(function()
                        local catalogRF = NetworkManager.getFunction(Enums.RemoteFunction.GetRobuxCatalog)
                        if catalogRF then
                            local ok, result = pcall(function() return catalogRF:InvokeServer() end)
                            if ok and type(result) == "table" then
                                _catalog = result
                                if _contentFrame then
                                    populateTab(_contentFrame, _activeTab)
                                end
                            end
                        end
                    end)
                end
            end
        end)
    end

    local vipRE = NetworkManager.getEvent(Enums.RemoteEvent.VIPStatusUpdate)
    if vipRE then
        vipRE.OnClientEvent:Connect(function(data: table)
            if type(data) == "table" then
                _vipStatus = data
                if _screenGui and _screenGui.Enabled and _activeTab == "Gamepasses" and _contentFrame then
                    task.spawn(function()
                        local catalogRF = NetworkManager.getFunction(Enums.RemoteFunction.GetRobuxCatalog)
                        if catalogRF then
                            local ok, result = pcall(function() return catalogRF:InvokeServer() end)
                            if ok and type(result) == "table" then
                                _catalog = result
                                populateTab(_contentFrame, "Gamepasses")
                            end
                        end
                    end)
                end
            end
        end)
    end
end

return RobuxShopUI
]====]
        results['RobuxShopUI'] = 'OK'
    else
        results['RobuxShopUI'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI.DailyRewardUI end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI end)
        if parentOk and parent then
            target = Instance.new('ModuleScript')
            target.Name = 'DailyRewardUI'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    DailyRewardUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Daily login reward 7-day calendar popup UI with live timer
             and celebratory claim feedback.

    RESPONSIBILITIES:
      • Displays 7-day reward streak grid
      • Interactive Claim button for today's active reward
      • Visual checkmarks on claimed days
      • Countdown timer to next day's reset
      • Emits ClaimDailyReward RemoteEvent to server

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > DailyRewardUI
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local TweenUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local DailyRewardUI = {}
local _initialized = false
local _screenGui: ScreenGui? = nil
local _cardFrame: Frame?     = nil

-- ─── UI Factory Helpers ───────────────────────────────────────────────────────
local GOLD  = Color3.fromRGB(255, 215, 0)
local DARK  = Color3.fromRGB(10, 14, 30)
local NAVY  = Color3.fromRGB(16, 24, 52)
local WHITE = Color3.fromRGB(240, 240, 240)
local GREY  = Color3.fromRGB(160, 165, 185)
local GREEN = Color3.fromRGB(40, 180, 80)

local function frame(parent, name, size, pos, color, alpha)
    local f = Instance.new("Frame")
    f.Name = name; f.Size = size; f.Position = pos or UDim2.new()
    f.BackgroundColor3 = color or DARK; f.BackgroundTransparency = alpha or 0
    f.BorderSizePixel = 0; f.Parent = parent; return f
end

local function label(parent, name, text, size, pos, color, fontSize, xAlign)
    local l = Instance.new("TextLabel")
    l.Name = name; l.Size = size; l.Position = pos or UDim2.new()
    l.Text = text; l.TextColor3 = color or WHITE
    l.TextSize = fontSize or 14; l.Font = Enum.Font.GothamBold
    l.BackgroundTransparency = 1; l.TextXAlignment = xAlign or Enum.TextXAlignment.Center
    l.Parent = parent; return l
end

local function corner(parent, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = parent; return c
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke"); s.Color = color or GOLD; s.Thickness = thickness or 1.5; s.Parent = parent; return s
end

-- ─── Build Screen ─────────────────────────────────────────────────────────────
local function buildScreen()
    if _screenGui then return end

    _screenGui = Instance.new("ScreenGui")
    _screenGui.Name = "DailyRewardGui"
    _screenGui.ResetOnSpawn = false
    _screenGui.DisplayOrder = 22
    _screenGui.Enabled = false
    _screenGui.Parent = PlayerGui

    -- Backdrop
    local backdrop = frame(_screenGui, "Backdrop", UDim2.new(1, 0, 1, 0), UDim2.new(), Color3.new(0,0,0), 0.55)
    backdrop.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            DailyRewardUI.close()
        end
    end)

    -- Card Container
    local card = frame(_screenGui, "DailyCard", UDim2.new(0, 680, 0, 480), UDim2.new(0.5, -340, 0.5, -240), DARK, 0.05)
    corner(card, 18)
    stroke(card, GOLD, 2)
    _cardFrame = card

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 36, 0, 36)
    closeBtn.Position = UDim2.new(1, -44, 0, 12)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = GOLD
    closeBtn.TextSize = 20
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(30, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = card
    corner(closeBtn, 18)
    closeBtn.Activated:Connect(function() DailyRewardUI.close() end)
end

-- ─── Render 7-Day Calendar ───────────────────────────────────────────────────
local function renderCalendar(statusData: table)
    if not _cardFrame then return end
    _cardFrame:ClearAllChildren()

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 36, 0, 36)
    closeBtn.Position = UDim2.new(1, -44, 0, 12)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = GOLD
    closeBtn.TextSize = 20
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(30, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = _cardFrame
    corner(closeBtn, 18)
    closeBtn.Activated:Connect(function() DailyRewardUI.close() end)

    label(_cardFrame, "Title", "🎁  DAILY LOGIN REWARDS", UDim2.new(1, 0, 0, 36), UDim2.new(0, 0, 0, 12), GOLD, 22)
    label(_cardFrame, "Sub", "Log in every day to claim exclusive rewards & maintain your streak!", UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 0, 48), GREY, 13)

    local schedule = statusData.Schedule or (GameConfig.PROGRESSION and GameConfig.PROGRESSION.DAILY_REWARDS) or {}
    local streak   = statusData.Streak or 1
    local claimed  = statusData.ClaimedToday == true

    local grid = frame(_cardFrame, "Grid", UDim2.new(1, -32, 0, 280), UDim2.new(0, 16, 0, 78), Color3.new(0,0,0), 1)

    for i, r in ipairs(schedule) do
        local isToday   = (i == streak) and not claimed
        local isClaimed = (i < streak) or (i == streak and claimed)

        local cardBg = isToday and NAVY or (isClaimed and Color3.fromRGB(15, 22, 38) or Color3.fromRGB(20, 26, 50))
        local strokeCol = isToday and GOLD or (isClaimed and GREEN or GREY)

        local posX, posY, cardW
        if i <= 4 then
            posX = (i - 1) * 162
            posY = 0
            cardW = 152
        else
            posX = (i - 5) * 218
            posY = 135
            cardW = 208
        end

        local itemCard = frame(grid, "Day_" .. i, UDim2.new(0, cardW, 0, 120), UDim2.new(0, posX, 0, posY), cardBg, 0)
        corner(itemCard, 10)
        stroke(itemCard, strokeCol, isToday and 2.5 or 1)

        label(itemCard, "DayTitle", "DAY " .. i, UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 0, 6), isToday and GOLD or WHITE, 12)
        label(itemCard, "Icon", r.Icon or "🎁", UDim2.new(1, 0, 0, 36), UDim2.new(0, 0, 0, 28), WHITE, 28)
        label(itemCard, "Name", r.Name or "Reward", UDim2.new(1, -8, 0, 22), UDim2.new(0, 4, 0, 68), isClaimed and GREEN or WHITE, 12)

        if isClaimed then
            label(itemCard, "ClaimedTag", "✓ CLAIMED", UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 1, -22), GREEN, 11)
        elseif isToday then
            label(itemCard, "TodayTag", "★ TODAY", UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 1, -22), GOLD, 11)
        end
    end

    -- Bottom Claim Button & Timer Area
    local claimBtn = Instance.new("TextButton")
    claimBtn.Name = "ClaimBtn"
    claimBtn.Size = UDim2.new(0, 260, 0, 48)
    claimBtn.Position = UDim2.new(0.5, -130, 1, -66)
    claimBtn.Font = Enum.Font.GothamBold
    claimBtn.TextSize = 16
    claimBtn.BorderSizePixel = 0
    claimBtn.Parent = _cardFrame
    corner(claimBtn, 12)

    if claimed then
        claimBtn.Text = "CLAIMED TODAY ✓"
        claimBtn.TextColor3 = WHITE
        claimBtn.BackgroundColor3 = Color3.fromRGB(40, 50, 70)
    else
        claimBtn.Text = "CLAIM TODAY'S REWARD 🎁"
        claimBtn.TextColor3 = DARK
        claimBtn.BackgroundColor3 = GOLD

        claimBtn.Activated:Connect(function()
            local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
            Net.fireServer(Enums.RemoteEvent.ClaimDailyReward)

            -- Animate button feedback
            claimBtn.Text = "CLAIMED! 🎉"
            claimBtn.BackgroundColor3 = GREEN
            claimBtn.TextColor3 = WHITE

            task.delay(1.2, DailyRewardUI.close)
        end)
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function DailyRewardUI.init()
    if _initialized then return end
    _initialized = true
    buildScreen()

    SignalBus:Connect(Enums.Signal.OpenDailyRewardUI, function(statusData: table?)
        DailyRewardUI.open(statusData)
    end)

    print("[DailyRewardUI] Initialized.")
end

function DailyRewardUI.open(statusData: table?)
    buildScreen()
    if not _screenGui or not _cardFrame then return end
    renderCalendar(statusData or {})
    _screenGui.Enabled = true
    TweenUtil.play(_cardFrame, "Spring", { Position = UDim2.new(0.5, -340, 0.5, -240) })
end

function DailyRewardUI.close()
    if _screenGui then _screenGui.Enabled = false end
end

return DailyRewardUI
]====]
        results['DailyRewardUI'] = 'OK'
    else
        results['DailyRewardUI'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI.InventoryUI end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI end)
        if parentOk and parent then
            target = Instance.new('ModuleScript')
            target.Name = 'InventoryUI'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    InventoryUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Full player inventory management & cosmetic equip UI.

    RESPONSIBILITIES:
      • Displays player's owned cosmetics across ALL catalogs
        (Coin Shop, Robux Store, Bundles, Lucky Spin, Daily Rewards)
      • Filter by categories (Bats, Balls, FX, Emotes, Titles, Frames, Auras)
      • Server-authoritative Equip & Unequip actions
      • Cosmetic preview capability
      • Real-time synchronization on inventory changes

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > InventoryUI
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local TweenUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local InventoryUI = {}
local _initialized = false
local _screenGui: ScreenGui? = nil
local _mainFrame: Frame?     = nil
local _gridFrame: ScrollingFrame? = nil
local _selectedCategory = "All"
local _inventoryData = { Owned = {}, Equipped = {}, Favorites = {}, ItemDetails = {} }

-- ─── UI Factory Helpers ───────────────────────────────────────────────────────
local GOLD  = Color3.fromRGB(255, 215, 0)
local DARK  = Color3.fromRGB(10, 14, 30)
local NAVY  = Color3.fromRGB(16, 24, 52)
local WHITE = Color3.fromRGB(240, 240, 240)
local GREY  = Color3.fromRGB(160, 165, 185)
local GREEN = Color3.fromRGB(40, 180, 80)

local function frame(parent, name, size, pos, color, alpha)
    local f = Instance.new("Frame")
    f.Name = name; f.Size = size; f.Position = pos or UDim2.new()
    f.BackgroundColor3 = color or DARK; f.BackgroundTransparency = alpha or 0
    f.BorderSizePixel = 0; f.Parent = parent; return f
end

local function label(parent, name, text, size, pos, color, fontSize, xAlign)
    local l = Instance.new("TextLabel")
    l.Name = name; l.Size = size; l.Position = pos or UDim2.new()
    l.Text = text; l.TextColor3 = color or WHITE
    l.TextSize = fontSize or 14; l.Font = Enum.Font.GothamBold
    l.BackgroundTransparency = 1; l.TextXAlignment = xAlign or Enum.TextXAlignment.Center
    l.Parent = parent; return l
end

local function corner(parent, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = parent; return c
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke"); s.Color = color or GOLD; s.Thickness = thickness or 1.5; s.Parent = parent; return s
end

-- ─── Build Screen ─────────────────────────────────────────────────────────────
local function buildScreen()
    if _screenGui then return end

    _screenGui = Instance.new("ScreenGui")
    _screenGui.Name = "InventoryGui"
    _screenGui.ResetOnSpawn = false
    _screenGui.DisplayOrder = 20
    _screenGui.Enabled = false
    _screenGui.Parent = PlayerGui

    -- Backdrop
    local backdrop = frame(_screenGui, "Backdrop", UDim2.new(1, 0, 1, 0), UDim2.new(), Color3.new(0,0,0), 0.55)
    backdrop.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            InventoryUI.close()
        end
    end)

    -- Main Container
    local main = frame(_screenGui, "MainFrame", UDim2.new(0, 760, 0, 540), UDim2.new(0.5, -380, 0.5, -270), DARK, 0.05)
    corner(main, 18)
    stroke(main, GOLD, 2)
    _mainFrame = main

    -- Header
    label(main, "Title", "🎒  COSMETIC INVENTORY", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 10), GOLD, 22)

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 36, 0, 36)
    closeBtn.Position = UDim2.new(1, -46, 0, 12)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = GOLD
    closeBtn.TextSize = 20
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(30, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = main
    corner(closeBtn, 18)
    closeBtn.Activated:Connect(function() InventoryUI.close() end)

    -- Category Tab Bar (All 8 Categories)
    local tabs = frame(main, "TabBar", UDim2.new(1, -32, 0, 38), UDim2.new(0, 16, 0, 56), NAVY, 0.3)
    corner(tabs, 8)

    local categories = { "All", "CricketBat", "BallSkin", "Celebration", "Emote", "Title", "Nameplate", "LobbyEffect" }
    local catNames   = { "All", "Bats 🏏", "Balls 🔴", "FX 🎆", "Emotes 🤸", "Titles 👑", "Frames 🖼️", "Auras ✨" }
    local tabW = 1 / #categories

    for i, cat in ipairs(categories) do
        local btn = Instance.new("TextButton")
        btn.Name = "Tab_" .. cat
        btn.Size = UDim2.new(tabW, -4, 1, -4)
        btn.Position = UDim2.new((i - 1) * tabW, 2, 0, 2)
        btn.Text = catNames[i]
        btn.TextColor3 = (_selectedCategory == cat) and GOLD or WHITE
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.BackgroundColor3 = (_selectedCategory == cat) and Color3.fromRGB(40, 50, 90) or Color3.fromRGB(20, 26, 50)
        btn.BorderSizePixel = 0
        btn.Parent = tabs
        corner(btn, 6)

        btn.Activated:Connect(function()
            _selectedCategory = cat
            InventoryUI.refreshGrid()
        end)
    end

    -- Item Scrolling Grid
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "ItemGrid"
    scroll.Size = UDim2.new(1, -32, 0, 410)
    scroll.Position = UDim2.new(0, 16, 0, 104)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 6
    scroll.ScrollBarImageColor3 = GOLD
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.Parent = main
    _gridFrame = scroll

    local layout = Instance.new("UIGridLayout")
    layout.CellSize = UDim2.new(0, 226, 0, 192)
    layout.CellPadding = UDim2.new(0, 12, 0, 12)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll
end

-- ─── Refresh Grid ─────────────────────────────────────────────────────────────
function InventoryUI.refreshGrid()
    if not _gridFrame then return end
    _gridFrame:ClearAllChildren()

    local layout = Instance.new("UIGridLayout")
    layout.CellSize = UDim2.new(0, 226, 0, 192)
    layout.CellPadding = UDim2.new(0, 12, 0, 12)
    layout.Parent = _gridFrame

    local rarityConfig = (GameConfig.PROGRESSION and GameConfig.PROGRESSION.RARITY_CONFIG) or {}
    local ownedMap     = _inventoryData.Owned or {}
    local equippedMap  = _inventoryData.Equipped or {}
    local itemDetails  = _inventoryData.ItemDetails or {}

    -- Build map of item details for lookup
    local detailLookup = {}
    for _, item in ipairs(itemDetails) do
        detailLookup[item.Id] = item
    end

    -- Also check shop items as fallback
    for _, item in ipairs((GameConfig.PROGRESSION and GameConfig.PROGRESSION.SHOP_ITEMS) or {}) do
        if not detailLookup[item.Id] then
            detailLookup[item.Id] = item
        end
    end

    local count = 0
    for itemId in pairs(ownedMap) do
        local item = detailLookup[itemId] or { Id = itemId, Name = itemId, Category = "CricketBat", Rarity = "Common", Icon = "📦" }

        if _selectedCategory == "All" or item.Category == _selectedCategory then
            count += 1
            local rInfo = rarityConfig[item.Rarity] or { Color = GOLD }
            local isEquipped = (equippedMap[item.Category] == item.Id)

            local card = frame(_gridFrame, "Owned_" .. item.Id, UDim2.new(), UDim2.new(), NAVY, 0.2)
            corner(card, 12)
            stroke(card, isEquipped and GOLD or rInfo.Color, isEquipped and 2.5 or 1.5)

            -- Icon / Rarity Header
            label(card, "Icon", item.Icon or "📦", UDim2.new(1, 0, 0, 42), UDim2.new(0, 0, 0, 8), WHITE, 32)
            label(card, "Name", item.Name, UDim2.new(1, -12, 0, 20), UDim2.new(0, 6, 0, 52), WHITE, 14)
            label(card, "Rarity", (item.Rarity or "Common") .. " · " .. (item.Category or "Cosmetic"),
                UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, 74), rInfo.Color, 11)

            -- Action Buttons: Preview & Equip
            local prevBtn = Instance.new("TextButton")
            prevBtn.Name = "PrevBtn"
            prevBtn.Size = UDim2.new(0, 44, 0, 32)
            prevBtn.Position = UDim2.new(0, 10, 1, -38)
            prevBtn.Text = "👁️"
            prevBtn.TextColor3 = WHITE
            prevBtn.TextSize = 14
            prevBtn.Font = Enum.Font.GothamBold
            prevBtn.BackgroundColor3 = Color3.fromRGB(40, 50, 80)
            prevBtn.BorderSizePixel = 0
            prevBtn.Parent = card
            corner(prevBtn, 8)

            prevBtn.Activated:Connect(function()
                SignalBus:Fire("PreviewCosmetic", item)
            end)

            -- Equip / Unequip Button
            local equipBtn = Instance.new("TextButton")
            equipBtn.Name = "EquipBtn"
            equipBtn.Size = UDim2.new(1, -68, 0, 32)
            equipBtn.Position = UDim2.new(0, 58, 1, -38)
            equipBtn.Font = Enum.Font.GothamBold
            equipBtn.TextSize = 13
            equipBtn.BorderSizePixel = 0
            equipBtn.Parent = card
            corner(equipBtn, 8)

            if isEquipped then
                equipBtn.Text = "EQUIPPED ✓"
                equipBtn.TextColor3 = DARK
                equipBtn.BackgroundColor3 = GOLD

                equipBtn.Activated:Connect(function()
                    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                    Net.fireServer(Enums.RemoteEvent.UnequipItem, { Category = item.Category })
                    task.delay(0.4, InventoryUI.fetchAndRefresh)
                end)
            else
                equipBtn.Text = "EQUIP"
                equipBtn.TextColor3 = WHITE
                equipBtn.BackgroundColor3 = GREEN

                equipBtn.Activated:Connect(function()
                    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                    Net.fireServer(Enums.RemoteEvent.EquipItem, { ItemId = item.Id })
                    task.delay(0.4, InventoryUI.fetchAndRefresh)
                end)
            end
        end
    end

    local rows = math.ceil(math.max(1, count) / 3)
    _gridFrame.CanvasSize = UDim2.new(0, 0, 0, rows * 204 + 20)
end

function InventoryUI.fetchAndRefresh()
    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local ok, inv = pcall(function()
        return Net.invokeServer(Enums.RemoteFunction.GetInventoryData)
    end)
    if ok and inv then
        _inventoryData = inv
        InventoryUI.refreshGrid()
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function InventoryUI.init()
    if _initialized then return end
    _initialized = true
    buildScreen()

    SignalBus:Connect(Enums.Signal.OpenInventoryUI, function()
        InventoryUI.open()
    end)

    print("[InventoryUI] Initialized.")
end

function InventoryUI.open()
    buildScreen()
    if not _screenGui or not _mainFrame then return end
    InventoryUI.fetchAndRefresh()
    _screenGui.Enabled = true
    TweenUtil.play(_mainFrame, "Spring", { Position = UDim2.new(0.5, -380, 0.5, -270) })
end

function InventoryUI.close()
    if _screenGui then _screenGui.Enabled = false end
end

return InventoryUI
]====]
        results['InventoryUI'] = 'OK'
    else
        results['InventoryUI'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI.LobbyGUI end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI end)
        if parentOk and parent then
            target = Instance.new('ModuleScript')
            target.Name = 'LobbyGUI'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    LobbyGUI.client.lua
    ══════════════════════════════════════════════════════════════════
    Programmatically constructs ALL ScreenGui instances that make up
    the Lobby HUD. Called once by LobbyController before any UI
    controllers are initialised.

    Creates:
      • LobbyHUD         — main HUD screen
        └─ ProfilePanel  — avatar + username + level badge (top-left)
        └─ StatsBar      — coins / wins / rank row (top-centre)
        └─ ButtonTray    — vertical button column (right side)
        └─ SettingsButton
      • LeaderboardPanel — four-column leaderboard sheet
      • QueuePanel       — queue station dialog (hidden by default)
      • NotificationFrame — toast container (bottom-centre)

    HUD design is dark-navy + gold theme matching the arena aesthetic.
    Uses Google Font Inter (Gotham on Roblox).

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > LobbyGUI
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LobbyGUI  = {}
local _built    = false

-- ─── Helpers ──────────────────────────────────────────────────────────────────
local GOLD  = Color3.fromRGB(255, 215, 0)
local NAVY  = Color3.fromRGB(10,  20,  55)
local DARK  = Color3.fromRGB(8,   14,  38)
local WHITE = Color3.fromRGB(240, 240, 240)
local GREEN = Color3.fromRGB(52,  170, 85)

local function tween(instance: Instance, duration: number, properties: table)
    TweenService:Create(instance, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties):Play()
end

local function frame(parent, name, size, pos, bgColor, transparency)
    local f = Instance.new("Frame")
    f.Name = name; f.Size = size; f.Position = pos or UDim2.new(0,0,0,0)
    f.BackgroundColor3 = bgColor or NAVY
    f.BackgroundTransparency = transparency or 0
    f.BorderSizePixel = 0; f.Parent = parent; return f
end

local function canvasGroup(parent, name, size, pos, bgColor, transparency)
    local cg = Instance.new("CanvasGroup")
    cg.Name = name; cg.Size = size; cg.Position = pos or UDim2.new(0,0,0,0)
    cg.BackgroundColor3 = bgColor or NAVY
    cg.BackgroundTransparency = transparency or 0
    cg.GroupTransparency = 0
    cg.BorderSizePixel = 0; cg.Parent = parent; return cg
end

local function label(parent, name, text, size, pos, color, font, xAlign)
    local l = Instance.new("TextLabel")
    l.Name = name; l.Size = size; l.Position = pos or UDim2.new(0,0,0,0)
    l.BackgroundTransparency = 1; l.Text = text
    l.TextColor3 = color or WHITE; l.Font = font or Enum.Font.GothamBold
    l.TextScaled = true
    l.TextXAlignment = xAlign or Enum.TextXAlignment.Center
    l.Parent = parent; return l
end

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 10)
    c.Parent = parent; return c
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or GOLD; s.Thickness = thickness or 1.5
    s.Transparency = 0.4; s.Parent = parent; return s
end

local function button(parent, name, text, size, pos, bgColor, textColor)
    local btn = Instance.new("TextButton")
    btn.Name = name; btn.Size = size; btn.Position = pos or UDim2.new(0,0,0,0)
    btn.BackgroundColor3 = bgColor or GOLD
    btn.TextColor3 = textColor or DARK
    btn.Font = Enum.Font.GothamBold; btn.TextScaled = true
    btn.Text = text; btn.BorderSizePixel = 0
    btn.AutoButtonColor = false; btn.Parent = parent; return btn
end

local function makeGui(name, zIndex, inset)
    local sg = Instance.new("ScreenGui")
    sg.Name = name; sg.ResetOnSpawn = false
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.IgnoreGuiInset = inset or false
    sg.DisplayOrder = zIndex or 0
    sg.Parent = LocalPlayer.PlayerGui
    return sg
end

-- ─── Build LobbyHUD ───────────────────────────────────────────────────────────
local function buildLobbyHUD()
    local sg = makeGui("LobbyHUD", 10)

    -- ── Profile Panel (top-left) ─────────────────────────────────────────────
    local profile = frame(sg, "ProfilePanel",
        UDim2.new(0, 240, 0, 80),
        UDim2.new(0, 14, 0, 14),
        DARK, 0.12)
    corner(profile, 14)
    stroke(profile, GOLD, 1.5)

    -- Avatar image placeholder
    local avatar = Instance.new("ImageLabel")
    avatar.Name = "Avatar"
    avatar.Size = UDim2.new(0, 56, 0, 56)
    avatar.Position = UDim2.new(0, 8, 0.5, -28)
    avatar.BackgroundColor3 = Color3.fromRGB(50, 60, 90)
    avatar.Image = ""   -- Populated by HUDController with thumbnail URL
    avatar.Parent = profile
    corner(avatar, 28)
    stroke(avatar, GOLD, 1.5)

    label(profile, "Username", "CricketPlayer", UDim2.new(0.6, 0, 0.45, 0),
        UDim2.new(0.28, 0, 0.05, 0), WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Left)

    -- Level badge
    local lvlBadge = frame(profile, "LevelBadge",
        UDim2.new(0, 70, 0, 24), UDim2.new(0.28, 0, 0.55, 0),
        Color3.fromRGB(255, 165, 0), 0)
    corner(lvlBadge, 6)
    label(lvlBadge, "LevelText", "⭐ LVL 1", UDim2.new(1,0,1,0), UDim2.new(), DARK, Enum.Font.GothamBold)

    -- Phase 6: VIP badge (hidden by default; shown by HUDController when VIP detected)
    local vipBadge = frame(profile, "VIPBadge",
        UDim2.new(0, 60, 0, 22), UDim2.new(0.28, 0, 0.55, 0),
        GOLD, 0)
    vipBadge.Visible = false
    corner(vipBadge, 5)
    label(vipBadge, "VIPLabel", "[VIP]", UDim2.new(1,0,1,0), UDim2.new(), DARK, Enum.Font.GothamBold)

    -- ── Stats Bar (top-centre) ────────────────────────────────────────────────
    local statsBar = frame(sg, "StatsBar",
        UDim2.new(0, 340, 0, 50),
        UDim2.new(0.5, -170, 0, 14),
        DARK, 0.12)
    corner(statsBar, 12)
    stroke(statsBar, GOLD, 1.2)

    local stats = {
        { icon = "🪙", id = "Coins",  val = "0"      },
        { icon = "🏅", id = "Wins",   val = "0 Wins" },
        { icon = "⭐", id = "Rank",   val = "Rookie"  },
    }
    local statW = 1 / #stats
    for i, s in ipairs(stats) do
        local sf = frame(statsBar, s.id .. "Stat",
            UDim2.new(statW, -4, 1, -8),
            UDim2.new((i-1)*statW, 2, 0, 4),
            Color3.new(0,0,0), 1)
        label(sf, "StatIcon", s.icon, UDim2.new(0.3, 0, 1, 0),
            UDim2.new(0,4,0,0), WHITE, Enum.Font.GothamBold)
        label(sf, "StatValue", s.val, UDim2.new(0.7, 0, 1, 0),
            UDim2.new(0.3,0,0,0), GOLD, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
    end

    -- ── Button Tray (right side, vertical) ───────────────────────────────────
    local BTN_DATA = {
        { id = "PlayBtn",           text = "▶  PLAY",            color = GREEN },
        { id = "PremiumShopBtn",    text = "💎  PREMIUM SHOP",    color = Color3.fromRGB(140, 80, 20) },
        { id = "LuckySpinBtn",      text = "🎰  LUCKY SPIN",      color = Color3.fromRGB(160, 40, 140) },
        { id = "ShopBtn",           text = "🛒  SHOP",            color = Color3.fromRGB(80,80,140) },
        { id = "InventoryBtn",      text = "🎒  INVENTORY",       color = Color3.fromRGB(60,100,60) },
        { id = "MissionsBtn",       text = "🎯  MISSIONS",        color = Color3.fromRGB(150,80,40) },
        { id = "AchievementsBtn",   text = "🏆  ACHIEVEMENTS",   color = Color3.fromRGB(160,120,30) },
        { id = "DailyBtn",          text = "🎁  DAILY REWARD",   color = Color3.fromRGB(180,80,20) },
        { id = "LeaderboardBtn",    text = "🏅  LEADERBOARD",    color = Color3.fromRGB(40,60,120) },
        { id = "SettingsBtn",       text = "⚙  SETTINGS",       color = Color3.fromRGB(60,60,80) },
    }
    local BTN_H = 36
    local BTN_GAP = 4
    local TRAY_H = #BTN_DATA * (BTN_H + BTN_GAP) - BTN_GAP

    local tray = frame(sg, "ButtonTray",
        UDim2.new(0, 175, 0, TRAY_H),
        UDim2.new(1, -190, 0.5, -TRAY_H/2),
        Color3.new(0,0,0), 1)

    for i, bd in ipairs(BTN_DATA) do
        local yOff = (i-1) * (BTN_H + BTN_GAP)
        local btn3 = button(tray, bd.id, bd.text,
            UDim2.new(1, 0, 0, BTN_H),
            UDim2.new(0, 0, 0, yOff),
            bd.color, WHITE)
        corner(btn3, 10)
        stroke(btn3, Color3.fromRGB(255,255,255), 1)

        -- Hover animation
        btn3.MouseEnter:Connect(function()
            TweenService_lite(btn3, 0.15, { BackgroundTransparency = 0.25 })
        end)
        btn3.MouseLeave:Connect(function()
            TweenService_lite(btn3, 0.15, { BackgroundTransparency = 0 })
        end)

        -- Phase 6: wire buttons
        if bd.id == "PremiumShopBtn" then
            btn3.Activated:Connect(function()
                SignalBus:Fire(Enums.Signal.OpenRobuxShopUI)
            end)
        elseif bd.id == "LuckySpinBtn" then
            btn3.Activated:Connect(function()
                SignalBus:Fire(Enums.Signal.OpenLuckySpinUI)
            end)
        end
    end

    return sg
end

-- Tiny local tween helper (avoid circular require of TweenUtil)
local _TS = game:GetService("TweenService")
function TweenService_lite(inst, t, goals)
    _TS:Create(inst, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals):Play()
end

-- ─── Build LeaderboardPanel ───────────────────────────────────────────────────
local function buildLeaderboardPanel()
    local sg = makeGui("LeaderboardPanel", 20)
    sg.Enabled = false   -- hidden by default; toggled by LeaderboardUIController

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 800, 0, 500),
        UDim2.new(0.5, -400, 0.5, -250),
        DARK, 0.06)
    corner(bg, 18)
    stroke(bg, GOLD, 2)

    label(bg, "Title", "🏅  LEADERBOARDS",
        UDim2.new(1,0,0,50), UDim2.new(0,0,0,0),
        GOLD, Enum.Font.GothamBold)

    local boards = {
        { id = "TopWins",     label = "🏅 Top Wins" },
        { id = "TopRank",     label = "⭐ Top Rank" },
        { id = "HighestLevel",label = "📈 Highest Level" },
        { id = "TopCoins",    label = "🪙 Top Coins" },
    }
    local colW = 1 / #boards
    for i, b in ipairs(boards) do
        local col = frame(bg, b.id .. "Col",
            UDim2.new(colW, -8, 1, -60),
            UDim2.new((i-1)*colW, 4, 0, 54),
            Color3.fromRGB(12, 20, 50), 0.1)
        corner(col, 10)
        label(col, "ColTitle", b.label,
            UDim2.new(1,0,0,38), UDim2.new(0,0,0,0),
            GOLD, Enum.Font.GothamBold)
        -- Rows (populated by LeaderboardUIController)
        local rowsFrame = frame(col, "Rows",
            UDim2.new(1,0,1,-42), UDim2.new(0,0,0,42),
            Color3.new(0,0,0), 1)
        for j=1,5 do
            local rowH = 1/5
            local rowBg = frame(rowsFrame, "Row"..j,
                UDim2.new(1,0,rowH,-2), UDim2.new(0,0,(j-1)*rowH,1),
                j%2==0 and Color3.fromRGB(18,30,65) or Color3.fromRGB(14,24,55), 0)
            label(rowBg,"Rank","#"..j, UDim2.new(0.15,0,1,0),UDim2.new(0,2,0,0),
                j<=3 and GOLD or Color3.fromRGB(180,180,180), Enum.Font.GothamBold)
            label(rowBg,"Name","---", UDim2.new(0.6,0,1,0),UDim2.new(0.15,0,0,0),
                WHITE, Enum.Font.Gotham, Enum.TextXAlignment.Left)
            label(rowBg,"Value","0", UDim2.new(0.25,0,1,0),UDim2.new(0.75,0,0,0),
                GOLD, Enum.Font.GothamBold)
        end
    end

    -- Close button
    local closeBtn = button(bg, "CloseBtn", "✕",
        UDim2.new(0, 40, 0, 40), UDim2.new(1, -46, 0, 8),
        Color3.fromRGB(180,40,40), WHITE)
    corner(closeBtn, 8)

    return sg
end

-- ─── Build QueuePanel ─────────────────────────────────────────────────────────
local function buildQueuePanel()
    local sg = makeGui("QueuePanel", 15)
    sg.Enabled = false

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 420, 0, 280),
        UDim2.new(0.5, -210, 0.5, -140),
        DARK, 0.08)
    corner(bg, 18)
    stroke(bg, Color3.fromRGB(52,200,90), 2)

    label(bg,"Title","🏏 JOIN QUEUE",
        UDim2.new(1,0,0,50),UDim2.new(0,0,0,8),GOLD,Enum.Font.GothamBold)
    label(bg,"QueueName","Ranked 1v1",
        UDim2.new(1,0,0,40),UDim2.new(0,0,0,58),WHITE,Enum.Font.GothamBold)
    label(bg,"StatusText","Finding your match...",
        UDim2.new(1,0,0,30),UDim2.new(0,0,0,108),Color3.fromRGB(180,180,180),Enum.Font.Gotham)
    label(bg,"CountdownText","⏱  --:--",
        UDim2.new(1,0,0,44),UDim2.new(0,0,0,140),GOLD,Enum.Font.GothamBold)

    local joinBtn = button(bg,"JoinBtn","▶ JOIN NOW",
        UDim2.new(0.8,0,0,48),UDim2.new(0.1,0,1,-62),Color3.fromRGB(52,200,90),WHITE)
    corner(joinBtn,12)
    local closeBtn2 = button(bg,"CloseBtn","Cancel",
        UDim2.new(0.4,0,0,32),UDim2.new(0.3,0,1,-26),Color3.fromRGB(100,30,30),WHITE)
    corner(closeBtn2,8)

    return sg
end

-- ─── Build NotificationFrame ──────────────────────────────────────────────────
local function buildNotificationFrame()
    local sg = makeGui("NotificationFrame", 100, true)

    local container = frame(sg,"Container",
        UDim2.new(0,360,0,400),
        UDim2.new(0.5,-180,1,-420),
        Color3.new(0,0,0),1)

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
    layout.Padding = UDim.new(0,8)
    layout.Parent = container

    return sg
end

-- ─── Build MatchFoundPanel ───────────────────────────────────────────────────────
local function buildMatchFoundPanel()
    local sg = makeGui("MatchFoundPanel", 50)
    sg.Enabled = false

    local overlay = frame(sg, "Overlay",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        Color3.fromRGB(0, 0, 0), 0.5)

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 460, 0, 320),
        UDim2.new(0.5, -230, 0.5, -160),
        DARK, 0.05)
    corner(bg, 20)
    stroke(bg, GOLD, 2.5)

    label(bg, "Title", "⚡ MATCH FOUND!",
        UDim2.new(1, 0, 0, 50), UDim2.new(0, 0, 0, 12), GOLD, Enum.Font.GothamBold)

    -- Opponent Section
    local oppFrame = frame(bg, "OpponentFrame",
        UDim2.new(0.88, 0, 0, 90), UDim2.new(0.06, 0, 0, 64),
        Color3.fromRGB(14, 24, 60), 0)
    corner(oppFrame, 12)
    stroke(oppFrame, Color3.fromRGB(80, 140, 245), 1.2)

    local oppAvatar = Instance.new("ImageLabel")
    oppAvatar.Name = "OpponentAvatar"
    oppAvatar.Size = UDim2.new(0, 64, 0, 64)
    oppAvatar.Position = UDim2.new(0, 12, 0.5, -32)
    oppAvatar.BackgroundColor3 = Color3.fromRGB(40, 50, 80)
    oppAvatar.Image = ""
    oppAvatar.Parent = oppFrame
    corner(oppAvatar, 32)
    stroke(oppAvatar, GOLD, 1.5)

    label(oppFrame, "OpponentTitle", "VS OPPONENT", UDim2.new(0.65, 0, 0.3, 0),
        UDim2.new(0.28, 0, 0.15, 0), Color3.fromRGB(180, 180, 200), Enum.Font.GothamBold, Enum.TextXAlignment.Left)

    label(oppFrame, "OpponentName", "Challenger", UDim2.new(0.65, 0, 0.45, 0),
        UDim2.new(0.28, 0, 0.42, 0), WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Left)

    -- Countdown ring / bar
    local timerBarBg = frame(bg, "TimerBarBg",
        UDim2.new(0.88, 0, 0, 14), UDim2.new(0.06, 0, 0, 166),
        Color3.fromRGB(20, 25, 45), 0)
    corner(timerBarBg, 7)

    local timerBarFill = frame(timerBarBg, "TimerBarFill",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        GOLD, 0)
    corner(timerBarFill, 7)

    label(bg, "CountdownText", "⏱  10s to accept",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 184), GOLD, Enum.Font.GothamBold)

    -- Action Buttons
    local acceptBtn = button(bg, "AcceptBtn", "✓  ACCEPT",
        UDim2.new(0.42, 0, 0, 52), UDim2.new(0.06, 0, 1, -68),
        GREEN, WHITE)
    corner(acceptBtn, 14)

    local declineBtn = button(bg, "DeclineBtn", "✕  DECLINE",
        UDim2.new(0.42, 0, 0, 52), UDim2.new(0.52, 0, 1, -68),
        Color3.fromRGB(180, 40, 40), WHITE)
    corner(declineBtn, 14)

    return sg
end

-- ─── Build LoadingScreenPanel ───────────────────────────────────────────────────
local function buildLoadingScreenPanel()
    local sg = makeGui("LoadingScreenPanel", 200, true)
    sg.Enabled = false

    local bg = frame(sg, "BG",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        DARK, 0)

    -- Ambient background glow accent
    local glow = frame(bg, "Glow",
        UDim2.new(0, 600, 0, 600), UDim2.new(0.5, -300, 0.5, -300),
        Color3.fromRGB(15, 30, 80), 0.5)
    corner(glow, 300)

    -- Match Type Header
    label(bg, "MatchTypeHeader", "🏆 RANKED 1v1",
        UDim2.new(1, 0, 0, 50), UDim2.new(0, 0, 0.1, 0),
        GOLD, Enum.Font.GothamBold)

    -- Opponent Card
    local card = frame(bg, "OpponentCard",
        UDim2.new(0, 480, 0, 140), UDim2.new(0.5, -240, 0.22, 0),
        Color3.fromRGB(12, 20, 50), 0)
    corner(card, 16)
    stroke(card, GOLD, 2)

    local oppAvatar = Instance.new("ImageLabel")
    oppAvatar.Name = "OpponentAvatar"
    oppAvatar.Size = UDim2.new(0, 100, 0, 100)
    oppAvatar.Position = UDim2.new(0, 20, 0.5, -50)
    oppAvatar.BackgroundColor3 = Color3.fromRGB(30, 40, 70)
    oppAvatar.Image = ""
    oppAvatar.Parent = card
    corner(oppAvatar, 50)
    stroke(oppAvatar, GOLD, 2)

    label(card, "VSTitle", "VERSUS", UDim2.new(0.6, 0, 0.3, 0),
        UDim2.new(0.32, 0, 0.18, 0), Color3.fromRGB(180, 180, 200), Enum.Font.GothamBold, Enum.TextXAlignment.Left)

    label(card, "OpponentName", "Challenger", UDim2.new(0.6, 0, 0.45, 0),
        UDim2.new(0.32, 0, 0.45, 0), WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Left)

    -- Loading Bar & Status
    local barBg = frame(bg, "LoadingBarBg",
        UDim2.new(0, 500, 0, 16), UDim2.new(0.5, -250, 0.58, 0),
        Color3.fromRGB(20, 30, 60), 0)
    corner(barBg, 8)

    local barFill = frame(barBg, "LoadingBarFill",
        UDim2.new(0, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        GREEN, 0)
    corner(barFill, 8)

    label(bg, "StatusText", "Reserving private match server...",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0.62, 0),
        WHITE, Enum.Font.Gotham)

    -- Tips Box
    local tipsBox = frame(bg, "TipsBox",
        UDim2.new(0, 600, 0, 70), UDim2.new(0.5, -300, 0.76, 0),
        Color3.fromRGB(10, 16, 40), 0.3)
    corner(tipsBox, 12)
    stroke(tipsBox, Color3.fromRGB(60, 80, 120), 1)

    label(tipsBox, "TipTitle", "💡 PRO TIP", UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 6), GOLD, Enum.Font.GothamBold)
    label(tipsBox, "TipText", "Predicting your opponent's number pattern is key!",
        UDim2.new(0.92, 0, 0, 34), UDim2.new(0.04, 0, 0, 30), WHITE, Enum.Font.Gotham, Enum.TextXAlignment.Center)

    return sg
end

-- ─── Build ResultsPanel ────────────────────────────────────────────────────────
local function buildResultsPanel()
    local sg = makeGui("ResultsPanel", 150)
    sg.Enabled = false

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 500, 0, 360),
        UDim2.new(0.5, -250, 0.5, -180),
        DARK, 0.05)
    corner(bg, 20)
    stroke(bg, GOLD, 2.5)

    label(bg, "Title", "🏆 MATCH FINISHED!",
        UDim2.new(1, 0, 0, 60), UDim2.new(0, 0, 0, 10), GOLD, Enum.Font.GothamBold)

    label(bg, "WinnerText", "CricketPlayer Won!",
        UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 80), WHITE, Enum.Font.GothamBold)

    local playAgainBtn = button(bg, "PlayAgainBtn", "🔄  PLAY AGAIN",
        UDim2.new(0.8, 0, 0, 54), UDim2.new(0.1, 0, 0, 160), GREEN, WHITE)
    corner(playAgainBtn, 14)

    local returnLobbyBtn = button(bg, "ReturnLobbyBtn", "🏛  RETURN TO LOBBY",
        UDim2.new(0.8, 0, 0, 46), UDim2.new(0.1, 0, 0, 230), Color3.fromRGB(60, 60, 90), WHITE)
    corner(returnLobbyBtn, 12)

    return sg
end

-- ─── Build PartyPanel ─────────────────────────────────────────────────────────
local function buildPartyPanel()
    local sg = makeGui("PartyPanel", 25)
    sg.Enabled = false

    local bg = frame(sg, "BG",
        UDim2.new(0, 240, 0, 180),
        UDim2.new(0, 14, 0.35, 0),
        DARK, 0.15)
    corner(bg, 12)
    stroke(bg, Color3.fromRGB(80, 160, 255), 1.5)

    label(bg, "Title", "👥 PARTY LOBBY",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 6), Color3.fromRGB(80, 160, 255), Enum.Font.GothamBold)

    label(bg, "MemberList", "1/2 Members",
        UDim2.new(1, 0, 0, 80), UDim2.new(0, 0, 0, 40), WHITE, Enum.Font.Gotham)

    local leaveBtn = button(bg, "LeavePartyBtn", "Leave Party",
        UDim2.new(0.8, 0, 0, 32), UDim2.new(0.1, 0, 1, -40), Color3.fromRGB(160, 40, 40), WHITE)
    corner(leaveBtn, 8)

    return sg
end

-- ─── Build ModeSelectPanel ───────────────────────────────────────────────────
-- Phase 5: Shown when player clicks PLAY. Lets them choose Ranked 1v1, 2v2, 3v3, or Practice.
local function buildModeSelectPanel()
    local sg = makeGui("ModeSelectPanel", 30)
    sg.Enabled = false

    local overlay = frame(sg, "Overlay",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        Color3.fromRGB(0, 0, 0), 0.45)

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 500, 0, 420),
        UDim2.new(0.5, -250, 0.5, -210),
        DARK, 0.06)
    corner(bg, 20)
    stroke(bg, GOLD, 2)

    label(bg, "Title", "🏏 SELECT MATCH MODE",
        UDim2.new(1, 0, 0, 50), UDim2.new(0, 0, 0, 8), GOLD, Enum.Font.GothamBold)

    local MODES = {
        { id="Ranked",   text="🏆 RANKED 1v1",    sub="Solo · MMR-Based · Placements",     color=Color3.fromRGB(220,160,0),   yOff=60  },
        { id="Team2v2",  text="🔥 TEAM 2v2",       sub="Quick Match · 2 vs 2 · Non-Ranked", color=Color3.fromRGB(40,140,220),  yOff=155 },
        { id="Team3v3",  text="⚡ TEAM 3v3",       sub="Quick Match · 3 vs 3 · Non-Ranked", color=Color3.fromRGB(140,60,220),  yOff=250 },
        { id="Practice",text="🎯 PRACTICE NETS",   sub="vs CPU Bot · No Stats",             color=Color3.fromRGB(40,140,60),   yOff=345 },
    }

    for _, modeData in ipairs(MODES) do
        local modeBtn = button(bg, "Mode_" .. modeData.id, modeData.text,
            UDim2.new(0.88, 0, 0, 72),
            UDim2.new(0.06, 0, 0, modeData.yOff),
            modeData.color, WHITE)
        corner(modeBtn, 14)
        stroke(modeBtn, Color3.fromRGB(255, 255, 255), 1)

        local subLabel = Instance.new("TextLabel")
        subLabel.Size = UDim2.new(0.7, 0, 0.35, 0)
        subLabel.Position = UDim2.new(0, 12, 0.58, 0)
        subLabel.BackgroundTransparency = 1
        subLabel.Text = modeData.sub
        subLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
        subLabel.Font = Enum.Font.Gotham
        subLabel.TextScaled = true
        subLabel.TextXAlignment = Enum.TextXAlignment.Left
        subLabel.Parent = modeBtn

        modeBtn.MouseEnter:Connect(function()
            tween(modeBtn, 0.12, { BackgroundTransparency = 0.25 })
        end)
        modeBtn.MouseLeave:Connect(function()
            tween(modeBtn, 0.12, { BackgroundTransparency = 0 })
        end)
    end

    local closeBtn = button(bg, "CloseBtn", "✕",
        UDim2.new(0, 40, 0, 40), UDim2.new(1, -46, 0, 8),
        Color3.fromRGB(180,40,40), WHITE)
    corner(closeBtn, 8)

    return sg
end

-- ─── Build TeamReadyPanel ────────────────────────────────────────────────────
-- Phase 5: Shown when a team match is assembled. Shows team A and team B slots with ready state.
local function buildTeamReadyPanel()
    local sg = makeGui("TeamReadyPanel", 40)
    sg.Enabled = false

    local overlay = frame(sg, "Overlay",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        Color3.fromRGB(0, 0, 0), 0.5)

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 620, 0, 380),
        UDim2.new(0.5, -310, 0.5, -190),
        DARK, 0.05)
    corner(bg, 20)
    stroke(bg, Color3.fromRGB(52, 180, 255), 2.5)

    label(bg, "Title", "⚡ MATCH FOUND!",
        UDim2.new(1, 0, 0, 46), UDim2.new(0, 0, 0, 6), GOLD, Enum.Font.GothamBold)
    label(bg, "Countdown", "Starting in: 30s",
        UDim2.new(1, 0, 0, 28), UDim2.new(0, 0, 0, 50), Color3.fromRGB(200, 200, 200), Enum.Font.Gotham)

    -- Team A column
    local teamACol = frame(bg, "TeamACol",
        UDim2.new(0.44, 0, 1, -100), UDim2.new(0.03, 0, 0, 82),
        Color3.fromRGB(20, 40, 80), 0.1)
    corner(teamACol, 12)
    stroke(teamACol, Color3.fromRGB(52, 140, 255), 1)
    label(teamACol, "TeamALabel", "🔵 TEAM A",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 4), Color3.fromRGB(52, 180, 255), Enum.Font.GothamBold)

    -- Slot container inside TeamACol
    local teamAFrame = frame(teamACol, "TeamAFrame",
        UDim2.new(1, 0, 1, -34), UDim2.new(0, 0, 0, 34),
        Color3.new(0,0,0), 1)

    -- Team B column
    local teamBCol = frame(bg, "TeamBCol",
        UDim2.new(0.44, 0, 1, -100), UDim2.new(0.53, 0, 0, 82),
        Color3.fromRGB(60, 20, 20), 0.1)
    corner(teamBCol, 12)
    stroke(teamBCol, Color3.fromRGB(220, 80, 60), 1)
    label(teamBCol, "TeamBLabel", "🔴 TEAM B",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 4), Color3.fromRGB(220, 100, 80), Enum.Font.GothamBold)

    local teamBFrame = frame(teamBCol, "TeamBFrame",
        UDim2.new(1, 0, 1, -34), UDim2.new(0, 0, 0, 34),
        Color3.new(0,0,0), 1)

    local readyBtn = button(bg, "ReadyBtn", "✓ READY!",
        UDim2.new(0.4, 0, 0, 46), UDim2.new(0.3, 0, 1, -56),
        GREEN, WHITE)
    corner(readyBtn, 14)

    return sg
end

-- ─── Build RankUpdatePanel ───────────────────────────────────────────────────
-- Phase 5: Post-ranked match popup showing MMR change and rank change.
local function buildRankUpdatePanel()
    local sg = makeGui("RankUpdatePanel", 120)
    sg.Enabled = false

    local bg = canvasGroup(sg, "BG",
        UDim2.new(0, 420, 0, 320),
        UDim2.new(0.5, -210, 0.5, -160),
        DARK, 0.05)
    corner(bg, 20)
    stroke(bg, GOLD, 2.5)

    label(bg, "ResultLabel", "✓ VICTORY",
        UDim2.new(1, 0, 0, 60), UDim2.new(0, 0, 0, 10), Color3.fromRGB(52, 200, 90), Enum.Font.GothamBold)

    label(bg, "MMRChange", "+25 MMR",
        UDim2.new(1, 0, 0, 70), UDim2.new(0, 0, 0, 72), GOLD, Enum.Font.GothamBold)

    label(bg, "NewMMRLabel", "Total MMR: 1025",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 148), Color3.fromRGB(180, 180, 200), Enum.Font.Gotham)

    -- Rank change display (hidden unless rank changed)
    local rankChangeFrame = frame(bg, "RankChangeFrame",
        UDim2.new(0.88, 0, 0, 50), UDim2.new(0.06, 0, 0, 188),
        Color3.fromRGB(20, 30, 60), 0)
    corner(rankChangeFrame, 10)
    rankChangeFrame.Visible = false

    label(rankChangeFrame, "OldRank", "🟤 Bronze",
        UDim2.new(0.35, 0, 1, 0), UDim2.new(0, 0, 0, 0), Color3.fromRGB(180, 120, 60), Enum.Font.GothamBold)
    label(rankChangeFrame, "Arrow", "→",
        UDim2.new(0.2, 0, 1, 0), UDim2.new(0.38, 0, 0, 0), GOLD, Enum.Font.GothamBold)
    label(rankChangeFrame, "NewRank", "⚪ Silver",
        UDim2.new(0.42, 0, 1, 0), UDim2.new(0.58, 0, 0, 0), Color3.fromRGB(200, 200, 200), Enum.Font.GothamBold)

    label(bg, "PlacementLabel", "Placement Match",
        UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 254), Color3.fromRGB(150, 150, 200), Enum.Font.Gotham)

    local closeBtn = button(bg, "CloseBtn", "✕",
        UDim2.new(0, 40, 0, 40), UDim2.new(1, -46, 0, 8),
        Color3.fromRGB(180,40,40), WHITE)
    corner(closeBtn, 8)

    return sg
end

-- ─── Build TeamCommPanel ─────────────────────────────────────────────────────
-- Phase 5: Quick-chat buttons during team matches. Visible only to teammates.
local function buildTeamCommPanel()
    local sg = makeGui("TeamCommPanel", 55)
    sg.Enabled = false

    local bg = frame(sg, "BG",
        UDim2.new(0, 200, 0, 360),
        UDim2.new(0, 14, 0.5, -180),
        DARK, 0.1)
    corner(bg, 14)
    stroke(bg, Color3.fromRGB(52, 180, 255), 1.5)

    label(bg, "Title", "👥 TEAM CHAT",
        UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 4), Color3.fromRGB(52, 180, 255), Enum.Font.GothamBold)

    local DEFAULT_TEAM_COMM = {
        { Id = "go_big",     Text = "GO BIG!",      Icon = "💥" },
        { Id = "play_safe",  Text = "PLAY SAFE!",   Icon = "🛡️" },
        { Id = "your_call",  Text = "YOUR CALL!",   Icon = "👋" },
        { Id = "nice",       Text = "NICE!",         Icon = "👏" },
        { Id = "good_one",   Text = "GOOD ONE!",    Icon = "🎯" },
        { Id = "we_got_this",Text = "WE GOT THIS!", Icon = "💪" },
        { Id = "focus",      Text = "FOCUS!",        Icon = "🎯" },
        { Id = "good_luck",  Text = "GOOD LUCK!",   Icon = "🍀" },
    }
    local comms = (GameConfig and GameConfig.TEAM_COMMUNICATION) or DEFAULT_TEAM_COMM
    for i, comm in ipairs(comms) do
        local yOff = 36 + (i-1) * 40
        local commBtn = button(bg, "Comm_" .. comm.Id, comm.Icon .. "  " .. comm.Text,
            UDim2.new(0.9, 0, 0, 34),
            UDim2.new(0.05, 0, 0, yOff),
            Color3.fromRGB(30, 60, 100), WHITE)
        corner(commBtn, 8)
        commBtn.TextScaled = true
    end

    return sg
end

-- ─── Public Build Function ────────────────────────────────────────────────────
function LobbyGUI.build()
    if _built then return end
    _built = true

    LobbyGUI.HUD            = buildLobbyHUD()
    LobbyGUI.Leaderboard    = buildLeaderboardPanel()
    LobbyGUI.Queue          = buildQueuePanel()
    LobbyGUI.Notifications  = buildNotificationFrame()
    LobbyGUI.MatchFound     = buildMatchFoundPanel()
    LobbyGUI.LoadingScreen  = buildLoadingScreenPanel()
    LobbyGUI.Results        = buildResultsPanel()
    LobbyGUI.Party          = buildPartyPanel()
    -- Phase 5 panels
    LobbyGUI.ModeSelect     = buildModeSelectPanel()
    LobbyGUI.TeamReady      = buildTeamReadyPanel()
    LobbyGUI.RankUpdate     = buildRankUpdatePanel()
    LobbyGUI.TeamComm       = buildTeamCommPanel()

    print("[LobbyGUI] All GUI built (Phase 6: PremiumShopBtn, VIPBadge added).")
end

return LobbyGUI

]====]
        results['LobbyGUI'] = 'OK'
    else
        results['LobbyGUI'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI.HUDController end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.StarterPlayer.StarterPlayerScripts.UI end)
        if parentOk and parent then
            target = Instance.new('ModuleScript')
            target.Name = 'HUDController'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    HUDController.client.lua
    ══════════════════════════════════════════════════════════════════
    Manages the LobbyHUD ScreenGui:
      • Populates the ProfilePanel (avatar thumbnail, username, level)
      • Populates the StatsBar (coins, wins, rank — from RemoteFunction)
      • Wires all ButtonTray buttons to their respective actions
      • Handles Tab → toggle HUD visibility via SignalBus
      • Phase 6: Shows/hides VIP badge + Coin Boost indicator

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > HUDController
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local ThumbnailType     = Enum.ThumbnailType
local ThumbnailSize     = Enum.ThumbnailSize

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local MathUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("MathUtil"))
local TweenUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))

local LocalPlayer = Players.LocalPlayer
local GUI         = LocalPlayer.PlayerGui

local HUDController = {}

local function getHUD(): ScreenGui
    return GUI:WaitForChild("LobbyHUD", 10) :: ScreenGui
end

-- ─── Populate Profile Panel ───────────────────────────────────────────────────
local function populateProfile(profile: { [string]: any })
    local hud     = getHUD()
    if not hud then return end
    local panel   = hud:FindFirstChild("ProfilePanel")
    if not panel  then return end

    -- Avatar thumbnail
    local avatar = panel:FindFirstChild("Avatar") :: ImageLabel?
    if avatar then
        local thumbUrl = Players:GetUserThumbnailAsync(
            profile.UserId,
            ThumbnailType.HeadShot,
            ThumbnailSize.Size100x100
        )
        avatar.Image = thumbUrl
    end

    -- Username
    local nameLabel = panel:FindFirstChild("Username") :: TextLabel?
    if nameLabel then
        nameLabel.Text = profile.Username
    end

    -- Level badge
    local lvlBadge = panel:FindFirstChild("LevelBadge")
    if lvlBadge then
        local lvlText = lvlBadge:FindFirstChild("LevelText") :: TextLabel?
        if lvlText then
            lvlText.Text = "⭐ LVL " .. (profile.Level or 1)
        end
    end

    -- Phase 6: Position VIPBadge next to level badge
    -- VIPBadge visibility is managed by updateVIPBadge() below.
    -- If profile carries MonetizationData, apply immediately.
    if profile.MonetizationData then
        local md = profile.MonetizationData
        local vipBadge = panel:FindFirstChild("VIPBadge")
        if vipBadge then
            vipBadge.Visible = md.IsVIP == true
        end
    end
end

-- ─── Populate Stats Bar ───────────────────────────────────────────────────────
local function populateStats(profile: { [string]: any })
    local hud   = getHUD()
    if not hud  then return end
    local bar   = hud:FindFirstChild("StatsBar")
    if not bar  then return end

    local function setStat(id, val)
        local statFrame = bar:FindFirstChild(id .. "Stat")
        if not statFrame then return end
        local valLabel = statFrame:FindFirstChild("StatValue") :: TextLabel?
        if valLabel then valLabel.Text = val end
    end

    setStat("Coins", MathUtil.formatNumber(profile.Coins or 0))
    setStat("Wins",  (profile.Wins  or 0) .. " Wins")
    setStat("Rank",  profile.Rank or "Rookie")
end

-- ─── Wire Buttons ─────────────────────────────────────────────────────────────
local function wireButtons()
    local hud   = getHUD()
    if not hud  then return end

    -- Profile Panel Click -> Inspect self profile
    local profilePanel = hud:FindFirstChild("ProfilePanel")
    if profilePanel then
        profilePanel.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                SignalBus:Fire(Enums.Signal.OpenProfileCard)
            end
        end)
    end

    local tray  = hud:FindFirstChild("ButtonTray")
    if not tray then return end

    -- Play button → toggle ModeSelectPanel
    local playBtn = tray:FindFirstChild("PlayBtn") :: TextButton?
    if playBtn then
        playBtn.Activated:Connect(function()
            local modeSg = GUI:FindFirstChild("ModeSelectPanel") :: ScreenGui?
            if modeSg then
                modeSg.Enabled = not modeSg.Enabled
            else
                SignalBus:Fire(Enums.Signal.UIToggle, Enums.Panel.Queue, true)
            end
        end)
    end

    -- Wire ModeSelectPanel buttons
    task.delay(1, function()
        local modeSg = GUI:FindFirstChild("ModeSelectPanel") :: ScreenGui?
        if not modeSg then return end
        local bg = modeSg:FindFirstChild("BG")
        if not bg then return end

        local closeBtn = bg:FindFirstChild("CloseBtn") :: TextButton?
        if closeBtn then
            closeBtn.Activated:Connect(function()
                modeSg.Enabled = false
            end)
        end

        local rankedBtn = bg:FindFirstChild("Mode_Ranked") :: TextButton?
        if rankedBtn then
            rankedBtn.Activated:Connect(function()
                modeSg.Enabled = false
                local NetworkManager = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))
                NetworkManager.fireServer(Enums.RemoteEvent.JoinQueue, "Ranked")
            end)
        end

        local team2Btn = bg:FindFirstChild("Mode_Team2v2") :: TextButton?
        if team2Btn then
            team2Btn.Activated:Connect(function()
                modeSg.Enabled = false
                local NetworkManager = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))
                NetworkManager.fireServer(Enums.RemoteEvent.JoinQueue, "Team2v2")
            end)
        end

        local team3Btn = bg:FindFirstChild("Mode_Team3v3") :: TextButton?
        if team3Btn then
            team3Btn.Activated:Connect(function()
                modeSg.Enabled = false
                local NetworkManager = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))
                NetworkManager.fireServer(Enums.RemoteEvent.JoinQueue, "Team3v3")
            end)
        end

        local practiceBtn = bg:FindFirstChild("Mode_Practice") :: TextButton?
        if practiceBtn then
            practiceBtn.Activated:Connect(function()
                modeSg.Enabled = false
                local NetworkManager = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))
                NetworkManager.fireServer(Enums.RemoteEvent.InteractObject, "PracticeEntrance")
            end)
        end
    end)

    -- Premium Shop button (Phase 6)
    local premShopBtn = tray:FindFirstChild("PremiumShopBtn") :: TextButton?
    if premShopBtn then
        premShopBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenRobuxShopUI)
        end)
    end

    -- Shop button
    local shopBtn = tray:FindFirstChild("ShopBtn") :: TextButton?
    if shopBtn then
        shopBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenShopUI)
        end)
    end

    -- Inventory button
    local invBtn = tray:FindFirstChild("InventoryBtn") :: TextButton?
    if invBtn then
        invBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenInventoryUI)
        end)
    end

    -- Missions button
    local misBtn = tray:FindFirstChild("MissionsBtn") :: TextButton?
    if misBtn then
        misBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenMissionsUI)
        end)
    end

    -- Achievements button
    local achBtn = tray:FindFirstChild("AchievementsBtn") :: TextButton?
    if achBtn then
        achBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenAchievementsUI)
        end)
    end

    -- Shop button
    local shopBtn = tray:FindFirstChild("ShopBtn") :: TextButton?
    if shopBtn then
        shopBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenShopUI)
        end)
    end

    -- Lucky Spin button
    local spinBtn = tray:FindFirstChild("LuckySpinBtn") :: TextButton?
    if spinBtn then
        spinBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenLuckySpinUI)
        end)
    end

    -- Daily Reward button
    local dailyBtn = tray:FindFirstChild("DailyBtn") :: TextButton?
    if dailyBtn then
        dailyBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenDailyRewardUI)
        end)
    end

    -- Leaderboard button
    local lbBtn = tray:FindFirstChild("LeaderboardBtn") :: TextButton?
    if lbBtn then
        lbBtn.Activated:Connect(function()
            local lbGui = GUI:FindFirstChild("LeaderboardPanel") :: ScreenGui?
            if lbGui then
                lbGui.Enabled = not lbGui.Enabled
            end
        end)
    end

    -- Tab key → toggle entire HUD
    SignalBus:Connect("Input_ToggleHUD", function()
        hud.Enabled = not hud.Enabled
    end)
end

-- ─── Animate HUD In ───────────────────────────────────────────────────────────
local function animateIn()
    local hud = getHUD()
    if not hud then return end

    -- Fade-in after camera intro completes
    local function doAnimateIn()
        local profile = hud:FindFirstChild("ProfilePanel")
        local stats   = hud:FindFirstChild("StatsBar")
        local tray    = hud:FindFirstChild("ButtonTray")
        for _, panel in ipairs({ profile, stats, tray }) do
            if panel then
                if panel:IsA("CanvasGroup") then
                    panel.GroupTransparency = 1
                    TweenUtil.play(panel, "Fade", { GroupTransparency = 0 })
                else
                    panel.BackgroundTransparency = 1
                    TweenUtil.play(panel, "Fade", { BackgroundTransparency = 0 })
                end
            end
        end
    end

    -- Wait for camera intro signal
    SignalBus:Once(Enums.Signal.CameraIntroComplete, function()
        task.wait(0.3)
        doAnimateIn()
    end)
end

-- ─── Phase 6: VIP Badge & Boost Indicator ─────────────────────────────────────
-- Called when VIPStatusUpdate fires from the server after gamepass detection.
local function updateVIPBadge(vipData: table)
    local hud = getHUD()
    if not hud then return end

    local panel = hud:FindFirstChild("ProfilePanel")
    if not panel then return end

    -- Show/hide VIP badge
    local vipBadge = panel:FindFirstChild("VIPBadge")
    if vipBadge then
        vipBadge.Visible = vipData.IsVIP == true
        if vipData.IsVIP then
            -- Shift LevelBadge left to make room for VIPBadge
            local lvlBadge = panel:FindFirstChild("LevelBadge")
            if lvlBadge then
                lvlBadge.Position = UDim2.new(0.28, 0, 0.55, 0)
                lvlBadge.Size = UDim2.new(0, 55, 0, 22)
            end
            vipBadge.Position = UDim2.new(0.28, 60, 0.55, 0)
        end
    end

    -- Show coin boost indicator in StatsBar
    local bar = hud:FindFirstChild("StatsBar")
    if bar then
        local coinStat = bar:FindFirstChild("CoinsStat")
        if coinStat then
            local icon = coinStat:FindFirstChild("StatIcon")
            if icon and icon:IsA("TextLabel") then
                icon.Text = vipData.HasCoinBoost and "🔥🪙" or "🪙"
            end
        end
    end
end

-- ─── Public API ──────────────────────────────────────────────────────────────────────
function HUDController.init()
    local Remotes  = ReplicatedStorage:WaitForChild("Remotes", 15)
    local fnFolder = Remotes:WaitForChild("Functions", 10)
    local getProfileRF = fnFolder:WaitForChild(Enums.RemoteFunction.GetPlayerProfile, 10) :: RemoteFunction

    -- Fetch profile from server
    task.spawn(function()
        local ok, profile = pcall(function()
            return getProfileRF:InvokeServer()
        end)
        if ok and profile then
            populateProfile(profile)
            populateStats(profile)
        end
    end)

    -- Real-time Profile Updates
    SignalBus:Connect(Enums.Signal.ProfileDataUpdated, function(profile: table)
        populateProfile(profile)
        populateStats(profile)
    end)

    wireButtons()
    animateIn()

    -- Phase 6: Listen for VIP status changes from the server
    local eventsFolder = ReplicatedStorage:WaitForChild("Remotes", 15):WaitForChild("Events", 10)
    local vipRE = eventsFolder:FindFirstChild(Enums.RemoteEvent.VIPStatusUpdate) :: RemoteEvent?
    if vipRE then
        vipRE.OnClientEvent:Connect(function(data: table)
            if type(data) == "table" then
                updateVIPBadge(data)
            end
        end)
    end

    print("[HUDController] Initialised (Phase 6: VIP badge + boost indicator active).")
end

return HUDController
]====]
        results['HUDController'] = 'OK'
    else
        results['HUDController'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.StarterPlayer.StarterPlayerScripts.Controllers.InteractionController end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.StarterPlayer.StarterPlayerScripts.Controllers end)
        if parentOk and parent then
            target = Instance.new('ModuleScript')
            target.Name = 'InteractionController'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    InteractionController.client.lua
    ══════════════════════════════════════════════════════════════════
    Receives AreaEntered / AreaLeft events from the server and shows
    or hides the interaction prompt UI.

    When the player presses the Interact input while a prompt is shown,
    fires an InteractObject RemoteEvent to the server.

    Works with the server-side InteractionSystem which does the actual
    proximity detection (at 5 Hz to save server resources).

    Prompt UI is built and managed by this controller (a lightweight
    BillboardGui above the target part) — NOT through StarterGui so
    it can track world-space objects.

    Location in Studio: StarterPlayer > StarterPlayerScripts > Controllers > InteractionController
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local GameConfig  = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local Remotes     = ReplicatedStorage:WaitForChild("Remotes", 15)
local Events      = Remotes:WaitForChild("Events", 10)
local areaRE      = Events:WaitForChild(Enums.RemoteEvent.AreaEntered, 10) :: RemoteEvent
local interactRE  = Events:WaitForChild(Enums.RemoteEvent.InteractObject, 10) :: RemoteEvent

local LocalPlayer = Players.LocalPlayer

local InteractionController = {}

-- Current active prompt info
local _activeTag: string? = nil
local _promptGui: ScreenGui? = nil
local _promptFrame: Frame? = nil
local _promptLabel: TextLabel? = nil
local _promptIcon: TextLabel? = nil

-- ─── Build the Screen Prompt UI ───────────────────────────────────────────────
local function buildPromptGui()
    local sg              = Instance.new("ScreenGui")
    sg.Name               = "InteractionPrompt"
    sg.ResetOnSpawn       = false
    sg.ZIndexBehavior     = Enum.ZIndexBehavior.Sibling
    sg.IgnoreGuiInset     = true
    sg.Parent             = LocalPlayer.PlayerGui

    local frame           = Instance.new("Frame")
    frame.Name            = "PromptFrame"
    frame.AnchorPoint     = Vector2.new(0.5, 1)
    frame.Position        = UDim2.new(0.5, 0, 0.88, 0)
    frame.Size            = UDim2.new(0, 380, 0, 66)
    frame.BackgroundColor3 = Color3.fromRGB(8, 14, 40)
    frame.BackgroundTransparency = 0.15
    frame.BorderSizePixel = 0
    frame.Visible         = false   -- hidden initially
    frame.Parent          = sg

    local corner          = Instance.new("UICorner")
    corner.CornerRadius   = UDim.new(0, 14)
    corner.Parent         = frame

    local stroke          = Instance.new("UIStroke")
    stroke.Color          = Color3.fromRGB(255, 215, 0)
    stroke.Thickness      = 2
    stroke.Transparency   = 0.3
    stroke.Parent         = frame

    -- Icon
    local icon            = Instance.new("TextLabel")
    icon.Name             = "Icon"
    icon.Size             = UDim2.new(0, 50, 1, 0)
    icon.BackgroundTransparency = 1
    icon.Text             = "🏏"
    icon.Font             = Enum.Font.GothamBold
    icon.TextScaled       = true
    icon.Parent           = frame

    -- Key badge [E]
    local keyBadge        = Instance.new("TextLabel")
    keyBadge.Name         = "KeyBadge"
    keyBadge.Size         = UDim2.new(0, 36, 0, 36)
    keyBadge.Position     = UDim2.new(0, 54, 0.5, -18)
    keyBadge.BackgroundColor3 = Color3.fromRGB(255, 215, 0)
    keyBadge.TextColor3   = Color3.fromRGB(10, 10, 20)
    keyBadge.Font         = Enum.Font.GothamBold
    keyBadge.Text         = "E"
    keyBadge.TextScaled   = true
    keyBadge.Parent       = frame

    Instance.new("UICorner", keyBadge).CornerRadius = UDim.new(0, 6)

    -- Label text
    local label           = Instance.new("TextLabel")
    label.Name            = "Label"
    label.Size            = UDim2.new(1, -110, 1, 0)
    label.Position        = UDim2.new(0, 100, 0, 0)
    label.BackgroundTransparency = 1
    label.Text            = "Interact"
    label.TextColor3      = Color3.fromRGB(240, 240, 240)
    label.Font            = Enum.Font.GothamBold
    label.TextScaled      = true
    label.TextXAlignment  = Enum.TextXAlignment.Left
    label.Parent          = frame

    _promptGui   = sg
    _promptFrame = frame
    _promptLabel = label
    _promptIcon  = icon

    return sg
end

-- ─── Show / Hide Prompt ───────────────────────────────────────────────────────
local function showPrompt(label: string, icon: string)
    if not _promptFrame then return end
    _promptLabel.Text = label
    _promptIcon.Text  = icon or "🏏"
    _promptFrame.Visible = true
    _promptFrame.Size    = UDim2.new(0, 340, 0, 60)
    TweenService:Create(_promptFrame, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 380, 0, 66)
    }):Play()
end

local function hidePrompt()
    if not _promptFrame then return end
    local tween = TweenService:Create(_promptFrame, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Size = UDim2.new(0, 320, 0, 54)
    })
    tween:Play()
    tween.Completed:Connect(function()
        if _promptFrame then
            _promptFrame.Visible = false
        end
    end)
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function InteractionController.init()
    buildPromptGui()

    -- Listen for server proximity events
    areaRE.OnClientEvent:Connect(function(data: { [string]: any })
        if data.Entered then
            _activeTag = data.Tag
            showPrompt(data.Label, data.Icon)
        else
            if _activeTag == data.Tag then
                _activeTag = nil
                hidePrompt()
            end
        end
    end)

    -- Forward interact input to server / client UI
    SignalBus:Connect("Input_Interact", function()
        if _activeTag then
            if _activeTag == "ShopEntrance" then
                SignalBus:Fire(Enums.Signal.OpenShopUI)
            elseif _activeTag == "LuckySpinArea" then
                SignalBus:Fire(Enums.Signal.OpenLuckySpinUI)
            else
                interactRE:FireServer(_activeTag)
            end
        end
    end)

    print("[InteractionController] Initialised.")
end

return InteractionController
]====]
        results['InteractionController'] = 'OK'
    else
        results['InteractionController'] = 'FAILED'
    end
end
do
    local ok, target = pcall(function() return game.StarterPlayer.StarterPlayerScripts.Controllers.LobbyController end)
    if not (ok and target) then
        local parentOk, parent = pcall(function() return game.StarterPlayer.StarterPlayerScripts.Controllers end)
        if parentOk and parent then
            target = Instance.new('LocalScript')
            target.Name = 'LobbyController'
            target.Parent = parent
            ok = true
        end
    end
    if ok and target then
        target.Source = [====[
--[[
    LobbyController.client.lua
    ══════════════════════════════════════════════════════════════════
    MAIN CLIENT ENTRY POINT for Hand Cricket Arena Phase 1.

    Responsibilities:
      1. Waits for the server to finish building (Remotes present)
      2. Loads and initialises all client controllers in order:
           CameraController → cinematic intro
           InputController  → unified input
           InteractionController → proximity prompts
      3. Loads client UI systems:
           HUDController, QueueUIController, LeaderboardUIController,
           NPCBubbleController, NotificationController
      4. Loads ambient and particle systems.
      5. Fires "ClientReady" signal when complete.

    Each controller is required here so LobbyController is the single
    authoritative initialisation point. Controllers must NOT depend on
    each other at require-time — use SignalBus for cross-controller
    communication.

    Location in Studio: StarterPlayer > StarterPlayerScripts > Controllers > LobbyController
    Type: LocalScript
    ══════════════════════════════════════════════════════════════════
--]]

-- ─── Services ─────────────────────────────────────────────────────────────────
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

-- ─── Shared modules ───────────────────────────────────────────────────────────
local Shared     = ReplicatedStorage:WaitForChild("Shared")
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

-- ─── Wait for Remotes ─────────────────────────────────────────────────────────
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 30)
assert(Remotes, "[LobbyController] FATAL: Remotes folder not found within 30s")

-- LobbyController lives inside StarterPlayerScripts/Controllers/
-- so script.Parent = Controllers folder, script.Parent.Parent = StarterPlayerScripts
local ControllersFolder = script.Parent                      -- Controllers/
local Scripts           = script.Parent.Parent               -- StarterPlayerScripts/
local UIFolder          = Scripts:WaitForChild("UI")
local SystemsFolder     = Scripts:WaitForChild("Systems")

-- ─── Initialise Order ─────────────────────────────────────────────────────────
-- We require and init each module sequentially so dependencies are available.

-- 1. Camera — must start first to run cinematic intro
local CameraController = require(ControllersFolder:WaitForChild("CameraController"))
CameraController.init()

-- 2. Input — abstract layer for keyboard / gamepad / touch
local InputController = require(ControllersFolder:WaitForChild("InputController"))
InputController.init()

-- 3. Interaction — proximity detection + prompt display
local InteractionController = require(ControllersFolder:WaitForChild("InteractionController"))
InteractionController.init()

-- 3.5. NetworkManager — centralized remotes bridge & signal relay (Phase 2)
local NetworkManager = require(SystemsFolder:WaitForChild("NetworkManager"))
NetworkManager.init()

-- 4. GUI (must be built before UI controllers try to find frames)
local LobbyGUI = require(UIFolder:WaitForChild("LobbyGUI"))
LobbyGUI.build()

-- 5. HUD
local HUDController = require(UIFolder:WaitForChild("HUDController"))
HUDController.init()

-- 6. Queue UI
local QueueUIController = require(UIFolder:WaitForChild("QueueUIController"))
QueueUIController.init()

-- 7. Leaderboard UI
local LeaderboardUIController = require(UIFolder:WaitForChild("LeaderboardUIController"))
LeaderboardUIController.init()

-- 8. NPC speech bubbles
local NPCBubbleController = require(UIFolder:WaitForChild("NPCBubbleController"))
NPCBubbleController.init()

-- 9. Notifications
local NotificationController = require(UIFolder:WaitForChild("NotificationController"))
NotificationController.init()

-- 9.5. Loading Screen, Live Feed, and Party UI Controllers (Phase 2B/3)
local LoadingScreenController = require(UIFolder:WaitForChild("LoadingScreenController"))
LoadingScreenController.init()

local LiveFeedController = require(UIFolder:WaitForChild("LiveFeedController"))
LiveFeedController.init()

local PartyUIController = require(UIFolder:WaitForChild("PartyUIController"))
PartyUIController.init()

-- 9.6. Phase 4 Progression UI Controllers
local PlayerProfileUI = require(UIFolder:WaitForChild("PlayerProfileUI"))
PlayerProfileUI.init()

local ShopUI = require(UIFolder:WaitForChild("ShopUI"))
ShopUI.init()

local InventoryUI = require(UIFolder:WaitForChild("InventoryUI"))
InventoryUI.init()

local MatchRewardUI = require(UIFolder:WaitForChild("MatchRewardUI"))
MatchRewardUI.init()

local DailyRewardUI = require(UIFolder:WaitForChild("DailyRewardUI"))
DailyRewardUI.init()

local AchievementUI = require(UIFolder:WaitForChild("AchievementUI"))
AchievementUI.init()

local MissionUI = require(UIFolder:WaitForChild("MissionUI"))
MissionUI.init()

-- 9.7. Phase 5: Ranked UI & Team Match Controllers
local RankedUIController = require(UIFolder:WaitForChild("RankedUIController"))
RankedUIController.init()

local TeamMatchController = require(ControllersFolder:WaitForChild("TeamMatchController"))
TeamMatchController.init()

-- 9.8. Phase 6: Monetization, Robux Shop & Lucky Spin Wheel UI
local RobuxShopUI = require(UIFolder:WaitForChild("RobuxShopUI"))
RobuxShopUI.init()

local SpinWheelUI = require(UIFolder:WaitForChild("SpinWheelUI"))
SpinWheelUI.init()

-- 10. Ambient (birds, wind sounds)
local AmbientSystem = require(SystemsFolder:WaitForChild("AmbientSystem"))
AmbientSystem.init()

-- 11. Particle effects
local ParticleSystem = require(SystemsFolder:WaitForChild("ParticleSystem"))
ParticleSystem.init()

-- 12. Match Controller
local MatchController = require(script.Parent:WaitForChild("MatchController"))
MatchController.init()


-- ─── Signal ClientReady ───────────────────────────────────────────────────────
-- All systems listen for this before doing per-player work.
SignalBus:Fire(Enums.Signal.PlayerJoined, LocalPlayer)

print("[LobbyController] All client systems initialised (including Phase 5 Ranked & Team systems).")
]====]
        results['LobbyController'] = 'OK'
    else
        results['LobbyController'] = 'FAILED'
    end
end
print('================ PHASE 6 SYNC RESULTS ================')
for k, v in pairs(results) do print(k .. ': ' .. v) end
return 'SYNC_COMPLETE'

