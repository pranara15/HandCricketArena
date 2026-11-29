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
        Ambient           = Color3.fromRGB(45, 45, 55),
        OutdoorAmbient    = Color3.fromRGB(55, 60, 70),
        Brightness        = 0.35,
        ClockTime         = 13.5,
        FogEnd            = 2000,
        FogColor          = Color3.fromRGB(160, 190, 220),
        ColorShift_Top    = Color3.fromRGB(150, 145, 135),
        ColorShift_Bottom = Color3.fromRGB(55, 75, 110),
    },
    Sunset = {
        Ambient           = Color3.fromRGB(55, 40, 30),
        OutdoorAmbient    = Color3.fromRGB(65, 45, 30),
        Brightness        = 0.30,
        ClockTime         = 18.5,
        FogEnd            = 900,
        FogColor          = Color3.fromRGB(200, 135, 80),
        ColorShift_Top    = Color3.fromRGB(150, 85, 30),
        ColorShift_Bottom = Color3.fromRGB(65, 30, 15),
    },
    Night = {
        Ambient           = Color3.fromRGB(35, 40, 55),
        OutdoorAmbient    = Color3.fromRGB(30, 35, 45),
        Brightness        = 0.20,
        ClockTime         = 22,
        FogEnd            = 1200,
        FogColor          = Color3.fromRGB(20, 25, 40),
        ColorShift_Top    = Color3.fromRGB(25, 35, 65),
        ColorShift_Bottom = Color3.fromRGB(10, 15, 30),
    },
}
GameConfig.DAY_CYCLE_DURATION = 0       -- 0 = lock to INITIAL_LIGHTING (no day/night cycle)
GameConfig.INITIAL_LIGHTING   = "Day"

-- ─── Audio ────────────────────────────────────────────────────────────────────
GameConfig.AUDIO = {
    -- Lobby Background Music Playlist (Add your own uploaded/licensed audio IDs here)
    BgMusicPlaylist = {
        { Title = "Arena Anthem", Id = "rbxassetid://142376088" },
    },
    BgMusic       = { Id = "rbxassetid://142376088",  Volume = 0.25, Looped = true },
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
    BatHit       = { Id = "rbxassetid://153092315", Volume = 0.8 },
    Wicket       = { Id = "rbxassetid://876939830", Volume = 0.85 },
    CrowdCheer   = { Id = "",                       Volume = 0.5, Looped = false },
    CrowdGroan   = { Id = "",                       Volume = 0.5 },
    CrowdBigCheer= { Id = "rbxassetid://876939830", Volume = 0.85 },
    Whistle      = { Id = "",                       Volume = 0.7 },
    CoinFlip     = { Id = "rbxassetid://153092315", Volume = 0.6 },
    CountdownBeep= { Id = "rbxassetid://153092315", Volume = 0.4 },
    FinalBeep    = { Id = "rbxassetid://876939830", Volume = 0.8 },
    Victory      = { Id = "rbxassetid://876939830", Volume = 1.0 },
    Defeat       = { Id = "rbxassetid://153092315", Volume = 0.7 },
    MilestoneRun = { Id = "rbxassetid://876939830", Volume = 0.9 },
    BallThrow    = { Id = "",                       Volume = 0.5 },
    Fireworks    = { Id = "rbxassetid://876939830", Volume = 0.85 },
    Ambient      = { Id = "",                       Volume = 0.15, Looped = false },
}

-- ─── Animation IDs (Phase 3) ─────────────────────────────────────────────────────
-- Set to 0 by default to use the built-in smooth procedural animation system (swing, stance, celebrations).
-- To use your own custom animations, publish them under your Roblox account and paste their IDs below.
GameConfig.ANIMATION_IDS = {
    Idle          = 0,
    BattingStance = 0,
    BowlingStance = 0,
    BatHit        = 0, -- Procedural bat swing when 0
    WicketReaction= 0, -- Procedural wicket reaction when 0
    Celebration   = 0, -- Procedural celebration cheer when 0
    Disappointed  = 0,
    Victory       = 0, -- Procedural victory celebration when 0
    Defeat        = 0, -- Procedural defeat slump when 0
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

    -- ─── Single Authoritative Cosmetic Catalog ──────────────────────────────────
    -- Central master registry for all cosmetic items across Coin Shop, Robux Store,
    -- Bundles, Lucky Spin, Daily Rewards, and VIP Perks.
    COSMETIC_CATALOG = {
        -- ═════════════════════════════════════════════════════════════════════
        -- ── NORMAL COIN SHOP PRODUCTS (Active For Purchase) ──────────────────
        -- ═════════════════════════════════════════════════════════════════════

        -- ── Bats ─────────────────────────────────────────────────────────────
        ["bat_flame_effect"] = {
            Id = "bat_flame_effect", ItemId = "bat_flame_effect", Name = "Flame Effect Bat",
            Category = "CricketBat", EquipType = "CricketBat", Rarity = "Legendary",
            Price = 10000, CoinPrice = 10000, Description = "Ignites every shot with fiery intensity.", Icon = "🔥",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },
        ["bat_golden"] = {
            Id = "bat_golden", ItemId = "bat_golden", Name = "Golden Colour Bat",
            Category = "CricketBat", EquipType = "CricketBat", Rarity = "Rare",
            Price = 2200, CoinPrice = 2200, Description = "A sleek willow bat coated in shimmering gold.", Icon = "🏏",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },

        -- ── Balls ────────────────────────────────────────────────────────────
        ["ball_flame_effect"] = {
            Id = "ball_flame_effect", ItemId = "ball_flame_effect", Name = "Flame Effect Ball",
            Category = "BallSkin", EquipType = "BallSkin", Rarity = "Legendary",
            Price = 10000, CoinPrice = 10000, Description = "Leaves a blazing fiery particle trail as it streaks.", Icon = "🔥",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },
        ["ball_nebula_sphere"] = {
            Id = "ball_nebula_sphere", ItemId = "ball_nebula_sphere", Name = "Nebula Sphere Ball",
            Category = "BallSkin", EquipType = "BallSkin", Rarity = "Mythic",
            Price = 12500, CoinPrice = 12500, Description = "Glows with the cosmic energy of deep space.", Icon = "🌌",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },
        ["ball_white"] = {
            Id = "ball_white", ItemId = "ball_white", Name = "White Ball",
            Category = "BallSkin", EquipType = "BallSkin", Rarity = "Rare",
            Price = 1500, CoinPrice = 1500, Description = "Pristine white match ball for day & night fixtures.", Icon = "⚪",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },
        ["ball_golden_sphere"] = {
            Id = "ball_golden_sphere", ItemId = "ball_golden_sphere", Name = "Golden Sphere Ball",
            Category = "BallSkin", EquipType = "BallSkin", Rarity = "Epic",
            Price = 3800, CoinPrice = 3800, Description = "Solid polished gold mirror sphere.", Icon = "🟡",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },

        -- ── Emotes ───────────────────────────────────────────────────────────
        ["emote_gentlemans_bow"] = {
            Id = "emote_gentlemans_bow", ItemId = "emote_gentlemans_bow", Name = "Gentleman's Bow",
            Category = "Emote", EquipType = "Emote", Rarity = "Legendary",
            Price = 2000, CoinPrice = 2000, Description = "Take a humble, graceful bow after a great innings.", Icon = "🙇",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },

        -- ── Title Cards ──────────────────────────────────────────────────────
        ["title_rookie_star"] = {
            Id = "title_rookie_star", ItemId = "title_rookie_star", Name = "Rookie Star",
            Category = "Title", EquipType = "Title", Rarity = "Common",
            Price = 1500, CoinPrice = 1500, Description = "A rising talent making their arena debut.", Icon = "⭐",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },
        ["title_century_master"] = {
            Id = "title_century_master", ItemId = "title_century_master", Name = "Century Master",
            Category = "Title", EquipType = "Title", Rarity = "Rare",
            Price = 2500, CoinPrice = 2500, Description = "Feared for relentless, triple-digit scoring runs.", Icon = "💯",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },
        ["title_spin_wizard"] = {
            Id = "title_spin_wizard", ItemId = "title_spin_wizard", Name = "Spin Wizard",
            Category = "Title", EquipType = "Title", Rarity = "Epic",
            Price = 3500, CoinPrice = 3500, Description = "Baffles rivals with magical deception and spin.", Icon = "🧙",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },
        ["title_handcricket_legend"] = {
            Id = "title_handcricket_legend", ItemId = "title_handcricket_legend", Name = "Hand Cricket Legend",
            Category = "Title", EquipType = "Title", Rarity = "Mythic",
            Price = 8000, CoinPrice = 8000, Description = "The pinnacle of honor in Hand Cricket Arena.", Icon = "👑",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },

        -- ── Borders / Frames ─────────────────────────────────────────────────
        ["border_golden"] = {
            Id = "border_golden", ItemId = "border_golden", Name = "Golden Border",
            Category = "Nameplate", EquipType = "Nameplate", Rarity = "Rare",
            Price = 1800, CoinPrice = 1800, Description = "Gleaming golden border for your player card.", Icon = "🖼️",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },
        ["border_fire"] = {
            Id = "border_fire", ItemId = "border_fire", Name = "Fire Border",
            Category = "Nameplate", EquipType = "Nameplate", Rarity = "Legendary",
            Price = 7500, CoinPrice = 7500, Description = "Fiery animated border outlining your profile.", Icon = "🔥",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },
        ["border_cyberpunk"] = {
            Id = "border_cyberpunk", ItemId = "border_cyberpunk", Name = "Cyberpunk Border",
            Category = "Nameplate", EquipType = "Nameplate", Rarity = "Epic",
            Price = 4000, CoinPrice = 4000, Description = "Electric neon cyberpunk frame with glowing edges.", Icon = "🌐",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },
        ["border_royal_amethyst"] = {
            Id = "border_royal_amethyst", ItemId = "border_royal_amethyst", Name = "Royal Amethyst Border",
            Category = "Nameplate", EquipType = "Nameplate", Rarity = "Mythic",
            Price = 8000, CoinPrice = 8000, Description = "Royal amethyst gemstone border fit for champions.", Icon = "💎",
            IsCoinPurchasable = true, IsRobuxPurchasable = false,
        },

        -- ═════════════════════════════════════════════════════════════════════
        -- ── PREMIUM ROBUX SHOP PRODUCTS (Active For Purchase) ────────────────
        -- ═════════════════════════════════════════════════════════════════════

        -- ── Premium Effects ──────────────────────────────────────────────────
        ["effect_thunder_strike"] = {
            Id = "effect_thunder_strike", ItemId = "effect_thunder_strike", Name = "Thunder Strike",
            Category = "Celebration", EquipType = "Celebration", Rarity = "Mythic",
            Price = 14000, CoinPrice = 14000, RobuxPrice = "R$199", RobuxLabel = "R$199", ProductId = 0,
            Description = "Call down thunder and lightning on match point.", Icon = "⚡",
            IsCoinPurchasable = true, IsRobuxPurchasable = true,
        },
        ["effect_grand_fireworks"] = {
            Id = "effect_grand_fireworks", ItemId = "effect_grand_fireworks", Name = "Grand Fireworks Celebration",
            Category = "Celebration", EquipType = "Celebration", Rarity = "Legendary",
            Price = 6500, CoinPrice = 6500, RobuxPrice = "R$149", RobuxLabel = "R$149", ProductId = 0,
            Description = "Ignite a massive celebration fireworks spectacle.", Icon = "🎆",
            IsCoinPurchasable = true, IsRobuxPurchasable = true,
        },

        -- ── Premium Emotes ───────────────────────────────────────────────────
        ["emote_back_flip"] = {
            Id = "emote_back_flip", ItemId = "emote_back_flip", Name = "Back Flip",
            Category = "Emote", EquipType = "Emote", Rarity = "Epic",
            Price = 2500, CoinPrice = 2500, RobuxPrice = "R$99", RobuxLabel = "R$99", ProductId = 0,
            Description = "Acrobatic victory flip to stun the audience.", Icon = "🤸",
            IsCoinPurchasable = true, IsRobuxPurchasable = true,
        },
        ["emote_spin_master"] = {
            Id = "emote_spin_master", ItemId = "emote_spin_master", Name = "Spin Master",
            Category = "Emote", EquipType = "Emote", Rarity = "Legendary",
            Price = 3000, CoinPrice = 3000, RobuxPrice = "R$149", RobuxLabel = "R$149", ProductId = 0,
            Description = "Spin the match ball effortlessly on your fingertip.", Icon = "🌀",
            IsCoinPurchasable = true, IsRobuxPurchasable = true,
        },

        -- ── Premium Player Effects (Cosmetic Only — Zero Gameplay Advantage) ─
        ["effect_speed"] = {
            Id = "effect_speed", ItemId = "effect_speed", Name = "Speed",
            Category = "LobbyEffect", EquipType = "LobbyEffect", Rarity = "Epic",
            Price = 4500, CoinPrice = 4500, RobuxPrice = "R$149", RobuxLabel = "R$149", ProductId = 0,
            Description = "Cosmetic speed trail of energy motes and wind lines (cosmetic only, zero gameplay advantage).", Icon = "💨",
            IsCoinPurchasable = true, IsRobuxPurchasable = true,
        },
        ["effect_stardust"] = {
            Id = "effect_stardust", ItemId = "effect_stardust", Name = "Stardust Around the Player",
            Category = "LobbyEffect", EquipType = "LobbyEffect", Rarity = "Rare",
            Price = 3500, CoinPrice = 3500, RobuxPrice = "R$99", RobuxLabel = "R$99", ProductId = 0,
            Description = "A glittering cloud of cosmic stardust surrounds your avatar.", Icon = "✨",
            IsCoinPurchasable = true, IsRobuxPurchasable = true,
        },
        ["effect_blazing_steps"] = {
            Id = "effect_blazing_steps", ItemId = "effect_blazing_steps", Name = "Blazing Steps",
            Category = "LobbyEffect", EquipType = "LobbyEffect", Rarity = "Legendary",
            Price = 12000, CoinPrice = 12000, RobuxPrice = "R$199", RobuxLabel = "R$199", ProductId = 0,
            Description = "Leave scorching flame footprints wherever you walk in the lobby.", Icon = "🔥",
            IsCoinPurchasable = true, IsRobuxPurchasable = true,
        },

        -- ═════════════════════════════════════════════════════════════════════
        -- ── LEGACY & BUNDLE ITEMS (Retained for existing ownership & bundles) ─
        -- ═════════════════════════════════════════════════════════════════════
        ["bat_classic_willow"] = {
            Id = "bat_classic_willow", ItemId = "bat_classic_willow", Name = "Classic Willow",
            Category = "CricketBat", EquipType = "CricketBat", Rarity = "Common",
            Price = 150, CoinPrice = 150, Description = "Traditional English willow bat.", Icon = "🏏",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["bat_golden_starter"] = {
            Id = "bat_golden_starter", ItemId = "bat_golden_starter", Name = "Golden Willow",
            Category = "CricketBat", EquipType = "CricketBat", Rarity = "Rare",
            Price = 300, CoinPrice = 300, Description = "A sleek willow bat with golden trims.", Icon = "🏏",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["bat_neon_blaster"] = {
            Id = "bat_neon_blaster", ItemId = "bat_neon_blaster", Name = "Neon Impulse",
            Category = "CricketBat", EquipType = "CricketBat", Rarity = "Epic",
            Price = 850, CoinPrice = 850, Description = "Futuristic neon glowing bat.", Icon = "⚡",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["bat_fire_striker"] = {
            Id = "bat_fire_striker", ItemId = "bat_fire_striker", Name = "Flame Striker",
            Category = "CricketBat", EquipType = "CricketBat", Rarity = "Legendary",
            Price = 2500, CoinPrice = 2500, Description = "Forged in extreme heat.", Icon = "🔥",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["bat_cyber_katana"] = {
            Id = "bat_cyber_katana", ItemId = "bat_cyber_katana", Name = "Cyber Katana",
            Category = "CricketBat", EquipType = "CricketBat", Rarity = "Mythic",
            Price = 6000, CoinPrice = 6000, Description = "Laser-edged high frequency cricket bat.", Icon = "🗡️",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["bat_diamond_elite"] = {
            Id = "bat_diamond_elite", ItemId = "bat_diamond_elite", Name = "Diamond Elite Bat",
            Category = "CricketBat", EquipType = "CricketBat", Rarity = "Mythic",
            Price = nil, CoinPrice = nil, RobuxPrice = "R$299", ProductId = 0,
            Description = "Forged from raw diamond — the bat of legends.", Icon = "💠",
            IsCoinPurchasable = false, IsRobuxPurchasable = false,
        },
        ["bat_cosmic_legend"] = {
            Id = "bat_cosmic_legend", ItemId = "bat_cosmic_legend", Name = "Cosmic Legend Bat",
            Category = "CricketBat", EquipType = "CricketBat", Rarity = "Limited",
            Price = nil, CoinPrice = nil, RobuxPrice = "R$399", ProductId = 0,
            Description = "Infused with the light of a dying star.", Icon = "🌌",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLimited = true,
        },
        ["ball_red_classic"] = {
            Id = "ball_red_classic", ItemId = "ball_red_classic", Name = "Classic Leather",
            Category = "BallSkin", EquipType = "BallSkin", Rarity = "Common",
            Price = 100, CoinPrice = 100, Description = "Traditional red leather match ball.", Icon = "🔴",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["ball_white_leather"] = {
            Id = "ball_white_leather", ItemId = "ball_white_leather", Name = "Pro White Leather",
            Category = "BallSkin", EquipType = "BallSkin", Rarity = "Rare",
            Price = 350, CoinPrice = 350, Description = "Pristine white ball for night matches.", Icon = "⚪",
            IsCoinPurchasable = false, IsRobuxPurchasable = false,
        },
        ["ball_golden_globe"] = {
            Id = "ball_golden_globe", ItemId = "ball_golden_globe", Name = "Golden Sphere",
            Category = "BallSkin", EquipType = "BallSkin", Rarity = "Epic",
            Price = 1000, CoinPrice = 1000, Description = "Pure gold mirror finish.", Icon = "🟡",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["ball_fireball"] = {
            Id = "ball_fireball", ItemId = "ball_fireball", Name = "Inferno Ball",
            Category = "BallSkin", EquipType = "BallSkin", Rarity = "Legendary",
            Price = 3000, CoinPrice = 3000, Description = "Leaves a fiery particle trail.", Icon = "🔥",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["ball_cosmic_nebula"] = {
            Id = "ball_cosmic_nebula", ItemId = "ball_cosmic_nebula", Name = "Nebula Sphere",
            Category = "BallSkin", EquipType = "BallSkin", Rarity = "Mythic",
            Price = 5500, CoinPrice = 5500, Description = "Glows with the energy of deep space.", Icon = "🌌",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["ball_neon_prism"] = {
            Id = "ball_neon_prism", ItemId = "ball_neon_prism", Name = "Neon Prism Ball",
            Category = "BallSkin", EquipType = "BallSkin", Rarity = "Mythic",
            Price = nil, CoinPrice = nil, RobuxPrice = "R$249", ProductId = 0,
            Description = "Refracts light into a trail of colours.", Icon = "🔮",
            IsCoinPurchasable = false, IsRobuxPurchasable = false,
        },
        ["celeb_backflip"] = {
            Id = "celeb_backflip", ItemId = "celeb_backflip", Name = "Victory Backflip",
            Category = "Celebration", EquipType = "Celebration", Rarity = "Epic",
            Price = 2500, CoinPrice = 2500, Description = "Show off with an acrobatic flip.", Icon = "🤸",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["celeb_fireworks"] = {
            Id = "celeb_fireworks", ItemId = "celeb_fireworks", Name = "Grand Fireworks",
            Category = "Celebration", EquipType = "Celebration", Rarity = "Legendary",
            Price = 6500, CoinPrice = 6500, Description = "Triggers a massive fireworks display.", Icon = "🎆",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["celeb_thunder_strike"] = {
            Id = "celeb_thunder_strike", ItemId = "celeb_thunder_strike", Name = "Thunder Strike",
            Category = "Celebration", EquipType = "Celebration", Rarity = "Mythic",
            Price = 14000, CoinPrice = 14000, Description = "Call down lightning on match point!", Icon = "⚡",
            IsCoinPurchasable = false, IsRobuxPurchasable = false,
        },
        ["celeb_confetti_blast"] = {
            Id = "celeb_confetti_blast", ItemId = "celeb_confetti_blast", Name = "Confetti Blast",
            Category = "Celebration", EquipType = "Celebration", Rarity = "Limited",
            Price = nil, CoinPrice = nil, RobuxPrice = "R$199", ProductId = 0,
            Description = "Celebrate victories with an explosion of confetti.", Icon = "🎉",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLimited = true,
        },
        ["emote_wave"] = {
            Id = "emote_wave", ItemId = "emote_wave", Name = "Friendly Wave",
            Category = "Emote", EquipType = "Emote", Rarity = "Common",
            Price = 1500, CoinPrice = 1500, Description = "Wave to your rival.", Icon = "👋",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["emote_bat_tap"] = {
            Id = "emote_bat_tap", ItemId = "emote_bat_tap", Name = "Ready Tap",
            Category = "Emote", EquipType = "Emote", Rarity = "Rare",
            Price = 2000, CoinPrice = 2000, Description = "Tap your bat in anticipation.", Icon = "🏏",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["emote_finger_spin"] = {
            Id = "emote_finger_spin", ItemId = "emote_finger_spin", Name = "Spin Master",
            Category = "Emote", EquipType = "Emote", Rarity = "Epic",
            Price = 3000, CoinPrice = 3000, Description = "Spin the ball deftly on your fingertip.", Icon = "🌀",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["emote_victory_bow"] = {
            Id = "emote_victory_bow", ItemId = "emote_victory_bow", Name = "Gentleman's Bow",
            Category = "Emote", EquipType = "Emote", Rarity = "Legendary",
            Price = 2000, CoinPrice = 2000, Description = "Take a humble bow after a century.", Icon = "🙇",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["title_rookie"] = {
            Id = "title_rookie", ItemId = "title_rookie", Name = "Rookie Striker",
            Category = "Title", EquipType = "Title", Rarity = "Common",
            Price = 1500, CoinPrice = 1500, Description = "Every legend starts somewhere.", Icon = "🏷️",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["title_arena_vip"] = {
            Id = "title_arena_vip", ItemId = "title_arena_vip", Name = "Arena VIP",
            Category = "Title", EquipType = "Title", Rarity = "Limited",
            Price = nil, CoinPrice = nil, RobuxPrice = "VIP Exclusive", ProductId = 0,
            Description = "A title worn only by the arena's most dedicated fans.", Icon = "🌟",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLimited = true,
        },
        ["title_hand_cricket_legend"] = {
            Id = "title_hand_cricket_legend", ItemId = "title_hand_cricket_legend", Name = "Hand Cricket Legend",
            Category = "Title", EquipType = "Title", Rarity = "Mythic",
            Price = 8000, CoinPrice = 8000, Description = "The ultimate mark of honor.", Icon = "👑",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["plate_gold_frame"] = {
            Id = "plate_gold_frame", ItemId = "plate_gold_frame", Name = "Gold Border",
            Category = "Nameplate", EquipType = "Nameplate", Rarity = "Rare",
            Price = 1800, CoinPrice = 1800, Description = "Golden frame for your profile.", Icon = "🖼️",
            IsCoinPurchasable = false, IsRobuxPurchasable = false,
        },
        ["plate_neon_cyber"] = {
            Id = "plate_neon_cyber", ItemId = "plate_neon_cyber", Name = "Cyberpunk Frame",
            Category = "Nameplate", EquipType = "Nameplate", Rarity = "Epic",
            Price = 4000, CoinPrice = 4000, Description = "Animated cyber neon outline.", Icon = "🌐",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["plate_royal_amethyst"] = {
            Id = "plate_royal_amethyst", ItemId = "plate_royal_amethyst", Name = "Royal Amethyst",
            Category = "Nameplate", EquipType = "Nameplate", Rarity = "Legendary",
            Price = 8000, CoinPrice = 8000, Description = "Gleaming purple gemstone border.", Icon = "💎",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["plate_neon_hexagon"] = {
            Id = "plate_neon_hexagon", ItemId = "plate_neon_hexagon", Name = "Hex Shield",
            Category = "Nameplate", EquipType = "Nameplate", Rarity = "Epic",
            Price = 3500, CoinPrice = 3500, Description = "Futuristic honeycomb plate.", Icon = "🛡️",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["plate_vip_crown"] = {
            Id = "plate_vip_crown", ItemId = "plate_vip_crown", Name = "VIP Crown Frame",
            Category = "Nameplate", EquipType = "Nameplate", Rarity = "Limited",
            Price = nil, CoinPrice = nil, RobuxPrice = "VIP Exclusive", ProductId = 0,
            Description = "The royal frame reserved for Arena VIPs.", Icon = "👑",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLimited = true,
        },
        ["effect_sparkle_aura"] = {
            Id = "effect_sparkle_aura", ItemId = "effect_sparkle_aura", Name = "Stardust Aura",
            Category = "LobbyEffect", EquipType = "LobbyEffect", Rarity = "Rare",
            Price = 3500, CoinPrice = 3500, Description = "Glittering golden sparkles around you.", Icon = "✨",
            IsCoinPurchasable = false, IsRobuxPurchasable = false,
        },
        ["effect_fire_trail"] = {
            Id = "effect_fire_trail", ItemId = "effect_fire_trail", Name = "Blazing Steps",
            Category = "LobbyEffect", EquipType = "LobbyEffect", Rarity = "Legendary",
            Price = 12000, CoinPrice = 12000, Description = "Leave embers wherever you run.", Icon = "🔥",
            IsCoinPurchasable = false, IsRobuxPurchasable = false,
        },
        ["effect_golden_dust"] = {
            Id = "effect_golden_dust", ItemId = "effect_golden_dust", Name = "Midas Footsteps",
            Category = "LobbyEffect", EquipType = "LobbyEffect", Rarity = "Mythic",
            Price = 15000, CoinPrice = 15000, Description = "Pure gold dust swirls at your feet.", Icon = "🪙",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
        ["theme_cosmic_stadium"] = {
            Id = "theme_cosmic_stadium", ItemId = "theme_cosmic_stadium", Name = "Cosmic Stadium Theme",
            Category = "StadiumTheme", EquipType = "StadiumTheme", Rarity = "Mythic",
            Price = nil, CoinPrice = nil, RobuxPrice = "R$499", ProductId = 0,
            Description = "Transform your home ground into an interstellar arena.", Icon = "🌠",
            IsCoinPurchasable = false, IsRobuxPurchasable = false, IsLegacy = true,
        },
    },

    -- Catalog list for Coin Shop (backward-compatible view)
    SHOP_ITEMS = {},

    -- ─── Lucky Spin Configuration ───────────────────────────────────────────────
    LUCKY_SPIN = {
        COOLDOWN_SECONDS      = 86400, -- 24 hours between free daily spins
        DUPLICATE_COIN_VALUE  = 250,   -- Coins awarded if a rolled cosmetic is already owned
        SLOTS = {
            { Index = 1, Type = "Coins",     Amount = 150,  Name = "150 Coins",      Icon = "🪙", Rarity = "Common",    Weight = 28, Color = Color3.fromRGB(255, 215, 0) },
            { Index = 2, Type = "XP",        Amount = 200,  Name = "200 XP",         Icon = "⭐", Rarity = "Common",    Weight = 25, Color = Color3.fromRGB(60, 160, 255) },
            { Index = 3, Type = "Coins",     Amount = 400,  Name = "400 Coins",      Icon = "🪙", Rarity = "Rare",      Weight = 18, Color = Color3.fromRGB(255, 180, 0) },
            { Index = 4, Type = "Cosmetic",  Id = "bat_golden", Name = "Golden Colour Bat", Icon = "🏏", Rarity = "Rare", Weight = 10, Color = Color3.fromRGB(255, 140, 0) },
            { Index = 5, Type = "Emote",     Id = "emote_spin_master",  Name = "Spin Master",  Icon = "🌀", Rarity = "Epic", Weight = 8,  Color = Color3.fromRGB(170, 60, 255) },
            { Index = 6, Type = "XP",        Amount = 500,  Name = "500 XP",         Icon = "⭐", Rarity = "Epic",      Weight = 6,  Color = Color3.fromRGB(100, 80, 255) },
            { Index = 7, Type = "Title",     Id = "title_spin_wizard",  Name = "Spin Wizard",  Icon = "🧙", Rarity = "Epic", Weight = 4,  Color = Color3.fromRGB(255, 50, 100) },
            { Index = 8, Type = "Coins",     Amount = 1200, Name = "JACKPOT! 1.2K 🪙",Icon = "🎰", Rarity = "Legendary", Weight = 1, Color = Color3.fromRGB(255, 225, 50) },
        },
    },
}

-- Populate SHOP_ITEMS dynamically from COSMETIC_CATALOG for backward compatibility
for _, item in pairs(GameConfig.PROGRESSION.COSMETIC_CATALOG) do
    if item.IsCoinPurchasable then
        table.insert(GameConfig.PROGRESSION.SHOP_ITEMS, item)
    end
end
table.sort(GameConfig.PROGRESSION.SHOP_ITEMS, function(a, b)
    return (a.Price or a.CoinPrice or 0) < (b.Price or b.CoinPrice or 0)
end)

-- Root alias for Lucky Spin config and Cosmetic Catalog
GameConfig.LUCKY_SPIN      = GameConfig.PROGRESSION.LUCKY_SPIN
GameConfig.COSMETIC_CATALOG = GameConfig.PROGRESSION.COSMETIC_CATALOG

--- Look up any cosmetic item by its ItemId from the authoritative catalog.
---@param itemId string
---@return table?
function GameConfig.getCosmetic(itemId: string): table?
    if not itemId or type(itemId) ~= "string" then return nil end
    return GameConfig.COSMETIC_CATALOG[itemId]
end

--- Get all cosmetics in the authoritative catalog as an array.
---@return table
function GameConfig.getAllCosmetics(): table
    local list = {}
    for _, item in pairs(GameConfig.COSMETIC_CATALOG) do
        table.insert(list, item)
    end
    return list
end

--- Get all cosmetics in a specific category.
---@param category string
---@return table
function GameConfig.getCosmeticsByCategory(category: string): table
    local list = {}
    for _, item in pairs(GameConfig.COSMETIC_CATALOG) do
        if category == "All" or item.Category == category then
            table.insert(list, item)
        end
    end
    return list
end

-- ─── Phase 6: Monetization Configuration ─────────────────────────────────────
--
-- STATUS LEGEND:
--   Real IDs entered → production-ready (will prompt real Roblox purchase)
--   MISSING_REAL_ID  → placeholder (0), NOT production-ready
--                      Create product in Creator Dashboard first, then replace.
--
-- NEVER invent IDs. NEVER treat MISSING_REAL_ID as a valid ProductId.
-- ProductId = MISSING_REAL_ID items are safely disabled in UI (COMING SOON).
--
-- CRITICAL: Nothing here grants a gameplay advantage. Cosmetics only.
-- ─────────────────────────────────────────────────────────────────────────────
local MISSING_REAL_ID = 0  -- Sentinel: this product has no real Creator Dashboard ID yet.

GameConfig.MONETIZATION = {

    -- ── Developer Products ─────────────────────────────────────────────────────
    -- Coin Bundles: repeatable developer products. Real IDs entered.
    -- All four Coin Bundle ProductIds have been created in the Creator Dashboard.
    COIN_BUNDLES = {
        { ProductId = 3709221914, Name = "Starter Pack",    Coins = 1500,  Label = "1,500 🪙",  RobuxLabel = "R$75"  },
        { ProductId = 3709222205, Name = "Player Pack",     Coins = 4500,  Label = "4,500 🪙",  RobuxLabel = "R$200" },
        { ProductId = 3709222367, Name = "Champion Pack",   Coins = 12000, Label = "12,000 🪙", RobuxLabel = "R$499" },
        { ProductId = 3709222558, Name = "Legend Bundle",   Coins = 30000, Label = "30,000 🪙", RobuxLabel = "R$999" },
    },

    -- Robux Cosmetics: mapped to authoritative catalog entries.
    -- ProductId = MISSING_REAL_ID (0) items will safely show "COMING SOON".
    -- Replace with real Creator Dashboard Developer Product IDs when created.
    ROBUX_COSMETICS = {
        -- ── Premium Effects ──────────────────────────────────────────────────
        {
            ProductId   = MISSING_REAL_ID,
            ItemId      = "effect_thunder_strike",
            Name        = "Thunder Strike",
            Category    = "Celebration",
            Rarity      = "Mythic",
            RobuxLabel  = "R$199",
            Description = "Call down thunder and lightning on match point.",
            Icon        = "⚡",
        },
        {
            ProductId   = MISSING_REAL_ID,
            ItemId      = "effect_grand_fireworks",
            Name        = "Grand Fireworks Celebration",
            Category    = "Celebration",
            Rarity      = "Legendary",
            RobuxLabel  = "R$149",
            Description = "Ignite a massive celebration fireworks spectacle.",
            Icon        = "🎆",
        },

        -- ── Premium Emotes ───────────────────────────────────────────────────
        {
            ProductId   = MISSING_REAL_ID,
            ItemId      = "emote_back_flip",
            Name        = "Back Flip",
            Category    = "Emote",
            Rarity      = "Epic",
            RobuxLabel  = "R$99",
            Description = "Acrobatic victory flip to stun the audience.",
            Icon        = "🤸",
        },
        {
            ProductId   = MISSING_REAL_ID,
            ItemId      = "emote_spin_master",
            Name        = "Spin Master",
            Category    = "Emote",
            Rarity      = "Legendary",
            RobuxLabel  = "R$149",
            Description = "Spin the match ball effortlessly on your fingertip.",
            Icon        = "🌀",
        },

        -- ── Premium Player Effects ───────────────────────────────────────────
        {
            ProductId   = MISSING_REAL_ID,
            ItemId      = "effect_speed",
            Name        = "Speed",
            Category    = "LobbyEffect",
            Rarity      = "Epic",
            RobuxLabel  = "R$149",
            Description = "Cosmetic speed trail of energy motes and wind lines (cosmetic only, zero gameplay advantage).",
            Icon        = "💨",
        },
        {
            ProductId   = MISSING_REAL_ID,
            ItemId      = "effect_stardust",
            Name        = "Stardust Around the Player",
            Category    = "LobbyEffect",
            Rarity      = "Rare",
            RobuxLabel  = "R$99",
            Description = "A glittering cloud of cosmic stardust surrounds your avatar.",
            Icon        = "✨",
        },
        {
            ProductId   = MISSING_REAL_ID,
            ItemId      = "effect_blazing_steps",
            Name        = "Blazing Steps",
            Category    = "LobbyEffect",
            Rarity      = "Legendary",
            RobuxLabel  = "R$199",
            Description = "Leave scorching flame footprints wherever you walk in the lobby.",
            Icon        = "🔥",
        },
    },

    -- ── Premium Bundles ───────────────────────────────────────────────────────
    -- Packaged offers containing multiple exclusive items at a value discount.
    -- ProductId = MISSING_REAL_ID (0) items will safely show "COMING SOON".
    BUNDLES = {
        {
            ProductId   = 3709300951,
            BundleId    = "bundle_champion",
            Name        = "Champion Grand Bundle",
            RobuxLabel  = "R$699",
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
            ProductId   = 3709301027,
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
            ProductId   = 3709301064,
            BundleId    = "bundle_all_star_fx",
            Name        = "All-Star FX Bundle",
            RobuxLabel  = "R$399",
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
            PassId  = 3709223169,           -- ✅ REAL ID: "VIP Arena Pass" Game Pass
            Name    = "VIP Arena Pass",
            Perk    = "VIP",
            Label   = "Exclusive VIP title, nameplate badge & lobby VIP tag.",
            Icon    = "👑",
        },
        {
            PassId  = MISSING_REAL_ID,      -- ⚠ MISSING: Create "Coin Booster" Game Pass
            Name    = "Coin Booster",
            Perk    = "CoinBoost",
            Label   = "Earn 1.5× coins from every match you play.",
            Icon    = "🪙",
        },
        {
            PassId  = MISSING_REAL_ID,      -- ⚠ MISSING: Create "XP Booster" Game Pass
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
    --
    -- BOOSTERS_ENABLED controls whether the multiplier is applied at all.
    -- Set to false (current state) because Coin Booster and XP Booster Game Passes
    -- do not yet have real Creator Dashboard PassIds. The multiplier architecture
    -- is preserved — simply flip BOOSTERS_ENABLED to true once real PassIds are entered.
    --
    -- COMPETITIVE IMPACT ASSESSMENT:
    --   These multipliers apply only to POST-MATCH coin/XP earnings.
    --   They have zero effect on: batting, bowling, wickets, number selection,
    --   MMR, rank, toss, timers, or any match outcome.
    --   Decision: DISABLED until real PassIds are available.
    BOOSTERS_ENABLED      = false,      -- ⚠ Set to true only after entering real PassIds above
    COIN_BOOST_MULTIPLIER = 1.5,
    XP_BOOST_MULTIPLIER   = 1.5,

    -- ── Battle Pass (Future-Ready Stub) ───────────────────────────────────────
    -- Set Enabled = true and populate Rewards when Battle Pass launches.
    BATTLE_PASS = {
        Enabled         = false,
        CurrentSeasonId = "BP_S1",
        PassId          = MISSING_REAL_ID,  -- ⚠ MISSING: Create Battle Pass Game Pass when ready
        FreeRewards     = {},
        PremiumRewards  = {},
    },

    -- ── Receipt Idempotency ───────────────────────────────────────────────────
    -- DataStore key prefix for persisting processed receipt IDs.
    RECEIPT_DATASTORE_NAME = "ProcessedReceipts_v1",
    RECEIPT_DATASTORE_KEY  = "PR_",  -- Prefix + userId, e.g. "PR_123456"
}


-- ─── Phase 7: Club System Configuration ──────────────────────────────────────
GameConfig.CLUBS = {
    -- Membership
    MAX_MEMBERS          = 30,   -- Max players per club
    MAX_ADMINS           = 5,    -- Max admin-role members per club
    INVITE_TIMEOUT       = 30,   -- Seconds before an invite expires

    -- Name validation
    NAME_MIN_LENGTH      = 3,
    NAME_MAX_LENGTH      = 24,
    NAME_ALLOWED_PATTERN = "^[%w%s%-_]+$",  -- Alphanumeric, spaces, hyphens, underscores
    NAME_BANNED_WORDS    = {},   -- Populate with filtered words as needed

    -- Creation
    CREATION_COST_COINS  = 0,    -- No coin cost (set > 0 to add a coin gate)
    CREATION_COOLDOWN    = 60,   -- Seconds before same player can create another club

    -- DataStore
    DATASTORE_NAME       = "HCA_Clubs_v1",
    DATASTORE_KEY_PREFIX = "Club_",
    SAVE_INTERVAL        = 300,  -- 5 minutes

    -- Progression: Club Levels
    -- Each entry: { Level, XPRequired, Reward }
    LEVELS = {
        { Level = 1,  XPRequired = 0,      Reward = nil },
        { Level = 2,  XPRequired = 500,     Reward = { Type = "Banner", Id = "banner_silver" } },
        { Level = 3,  XPRequired = 1500,    Reward = { Type = "Badge",  Id = "badge_level3" } },
        { Level = 4,  XPRequired = 3500,    Reward = { Type = "Banner", Id = "banner_gold" } },
        { Level = 5,  XPRequired = 7000,    Reward = { Type = "Title",  Id = "title_club_elite" } },
        { Level = 6,  XPRequired = 13000,   Reward = { Type = "Banner", Id = "banner_platinum" } },
        { Level = 7,  XPRequired = 22000,   Reward = { Type = "Badge",  Id = "badge_level7" } },
        { Level = 8,  XPRequired = 35000,   Reward = { Type = "Banner", Id = "banner_diamond" } },
        { Level = 9,  XPRequired = 55000,   Reward = { Type = "Title",  Id = "title_club_legend" } },
        { Level = 10, XPRequired = 90000,   Reward = { Type = "Banner", Id = "banner_champion" } },
    },
    MAX_LEVEL = 10,

    -- XP earned by club for member actions
    XP_PER_MATCH_PLAYED  = 10,
    XP_PER_WIN           = 25,
    XP_PER_TEAM_WIN      = 35,
    XP_PER_RANKED_WIN    = 40,
    XP_EVENT_BONUS       = 20,   -- Extra XP per event objective completed
}

-- ─── Phase 7: Event System Configuration ─────────────────────────────────────
GameConfig.EVENTS = {
    DATASTORE_NAME       = "HCA_EventProgress_v1",
    DATASTORE_KEY_PREFIX = "EP_",          -- prefix + userId + "_" + eventId
    SAVE_INTERVAL        = 120,            -- Save event progress every 2 min
    MAX_CONCURRENT       = 3,             -- Max events active at once

    -- Event definitions (configurable, can be updated each season)
    -- StartTime / EndTime: os.time() based Unix timestamps (0 = use Duration from server start for testing)
    DEFINITIONS = {
        {
            EventId     = "evt_welcome_week",
            Name        = "Welcome Week",
            Description = "Kick off the season! Win matches and score runs to earn exclusive rewards.",
            Icon        = "🏏",
            Type        = "Win",  -- Enums.EventType
            Target      = 5,      -- Win 5 matches
            StartTime   = 0,      -- 0 = immediately active on server start (dev/testing)
            Duration    = 604800, -- 7 days in seconds
            Rewards = {
                { Type = "Coins", Amount = 500,  Milestone = 1 },  -- after 1 win
                { Type = "Coins", Amount = 1000, Milestone = 3 },  -- after 3 wins
                { Type = "Title", Id = "title_event_winner", Milestone = 5 }, -- after 5 wins
            },
            LeaderboardMetric = "Wins",
            IsPublic = true,
        },
        {
            EventId     = "evt_run_machine",
            Name        = "Run Machine Challenge",
            Description = "Score 250 runs across any matches to prove your batting prowess.",
            Icon        = "🎯",
            Type        = "Runs",
            Target      = 250,
            StartTime   = 0,
            Duration    = 604800,
            Rewards = {
                { Type = "Coins", Amount = 300,  Milestone = 100 },
                { Type = "XP",    Amount = 500,  Milestone = 200 },
                { Type = "Coins", Amount = 1500, Milestone = 250 },
            },
            LeaderboardMetric = "Runs",
            IsPublic = true,
        },
        {
            EventId     = "evt_wicket_hunter",
            Name        = "Wicket Hunter",
            Description = "Take 25 wickets in any mode to earn the Wicket Master badge.",
            Icon        = "⚡",
            Type        = "Wickets",
            Target      = 25,
            StartTime   = 0,
            Duration    = 604800,
            Rewards = {
                { Type = "Coins",  Amount = 400,  Milestone = 10 },
                { Type = "Coins",  Amount = 1200, Milestone = 25 },
            },
            LeaderboardMetric = "Wickets",
            IsPublic = true,
        },
        {
            EventId     = "evt_team_spirit",
            Name        = "Team Spirit",
            Description = "Win 3 team matches (2v2 or 3v3) with your club mates.",
            Icon        = "🤝",
            Type        = "TeamPlay",
            Target      = 3,
            StartTime   = 0,
            Duration    = 604800,
            Rewards = {
                { Type = "Coins",  Amount = 600,  Milestone = 1 },
                { Type = "Coins",  Amount = 2000, Milestone = 3 },
            },
            LeaderboardMetric = "TeamWins",
            IsPublic = true,
        },
    },
}

-- ─── Phase 7: Hall of Fame Configuration ─────────────────────────────────────
GameConfig.HALL_OF_FAME = {
    DATASTORE_NAME   = "HCA_HallOfFame_v1",
    TOP_ENTRIES      = 10,   -- Records stored per category per season
    CATEGORIES = {
        "SeasonChampion",    -- Highest MMR at season end
        "HighestMMR",        -- Peak MMR achieved during season
        "TopWinStreak",      -- Longest win streak
        "TopClub",           -- Club with most XP
        "TopRuns",           -- Most total runs in a season
        "TopWickets",        -- Most total wickets in a season
    },
}

-- ─── Phase 7: Global Leaderboards Configuration ───────────────────────────────
GameConfig.GLOBAL_LEADERBOARDS = {
    REFRESH_INTERVAL = 60,   -- Seconds between DataStore reads for leaderboard refresh
    BROADCAST_INTERVAL = 60, -- Seconds between pushing updated LB to all clients
    TOP_ENTRIES      = 10,   -- Entries per board displayed

    -- OrderedDataStore names for each leaderboard board
    BOARDS = {
        { Id = "TopMMR",           Name = "Top MMR",              Icon = "🏆", DataStore = "HCA_LB_MMR_v1",       Unit = "MMR"     },
        { Id = "TopWins",          Name = "Top Wins",             Icon = "🥇", DataStore = "HCA_LB_Wins_v1",      Unit = "Wins"    },
        { Id = "TopWinStreak",     Name = "Best Win Streak",      Icon = "🔥", DataStore = "HCA_LB_Streak_v1",    Unit = "Streak"  },
        { Id = "TopRuns",          Name = "Top Runs",             Icon = "🏏", DataStore = "HCA_LB_Runs_v1",      Unit = "Runs"    },
        { Id = "TopWickets",       Name = "Top Wickets",          Icon = "⚡", DataStore = "HCA_LB_Wickets_v1",   Unit = "Wickets" },
        { Id = "ClubXP",           Name = "Club Rankings (XP)",   Icon = "🏅", DataStore = "HCA_LB_ClubXP_v1",   Unit = "XP"      },
        { Id = "ClubWins",         Name = "Club Rankings (Wins)", Icon = "🏆", DataStore = "HCA_LB_ClubWins_v1", Unit = "Wins"    },
    },
}

-- ─── Phase 7: Community Announcements Configuration ───────────────────────────
GameConfig.ANNOUNCEMENTS = {
    -- Minimum seconds between any two announcements (anti-spam)
    MIN_INTERVAL     = 120,   -- 2 minutes
    -- Announcements cycle through in order; set Enabled = false to skip
    MESSAGES = {
        { Id = "weekend_xp",  Text = "🌟 Weekend Bonus XP is LIVE! Earn 1.5× XP this weekend!",   Enabled = false },
        { Id = "new_event",   Text = "🎯 A new Event Challenge is now LIVE! Check the Event Board!", Enabled = true  },
        { Id = "season_end",  Text = "⏳ Season ends in 3 days — climb the ranks while you can!",   Enabled = false },
        { Id = "club_chall",  Text = "🏅 Club Challenge is LIVE! Earn Club XP to level up!",        Enabled = true  },
        { Id = "daily_spin",  Text = "🎰 Don't forget your FREE Daily Spin! Visit the Spin Wheel.",  Enabled = true  },
        { Id = "welcome",     Text = "🏏 Welcome to Hand Cricket Arena! Join a Club to get started!",Enabled = true  },
    },
}

-- ─── Phase 7: Spectator System Configuration ─────────────────────────────────
GameConfig.SPECTATOR = {
    MAX_SPECTATORS_PER_MATCH = 10,   -- Max spectators allowed per match session
    CYCLE_INTERVAL           = 0,    -- Seconds before auto-cycling target (0 = manual only)
    -- Match types that are spectatable when public
    SPECTATABLE_MODES = {
        ["RANKED_1V1"] = true,
        ["TEAM_2V2"]   = true,
        ["TEAM_3V3"]   = true,
        ["PRACTICE"]   = false,  -- Practice is always private
    },
}

-- ─── Leaderboard Defaults & World Billboard Configuration ─────────────────────
GameConfig.PLACEHOLDER_BOARD_DATA = {
    ["Top Wins"] = {
        { "ViratK_Fan", 142 },
        { "CricketKing99", 128 },
        { "SpinMaster", 105 },
        { "DhoniFinisher", 94 },
        { "BlazeStriker", 82 },
    },
    ["Top Rank"] = {
        { "CricketKing99", 2450 },
        { "ViratK_Fan", 2380 },
        { "SuperStriker", 2150 },
        { "MasterBlaster", 1980 },
        { "DhoniFinisher", 1850 },
    },
    ["Highest Level"] = {
        { "CricketKing99", 48 },
        { "ViratK_Fan", 44 },
        { "SpinMaster", 39 },
        { "SuperStriker", 35 },
        { "BlazeStriker", 31 },
    },
    ["Top Coins"] = {
        { "CricketKing99", 85400 },
        { "ViratK_Fan", 62100 },
        { "SuperStriker", 49500 },
        { "SpinMaster", 38200 },
        { "DhoniFinisher", 29800 },
    },
    ["Top MMR"] = {
        { "CricketKing99", 2450 },
        { "ViratK_Fan", 2380 },
        { "SuperStriker", 2150 },
        { "MasterBlaster", 1980 },
        { "DhoniFinisher", 1850 },
    },
    ["Most Wins"] = {
        { "ViratK_Fan", 142 },
        { "CricketKing99", 128 },
        { "SpinMaster", 105 },
        { "DhoniFinisher", 94 },
        { "BlazeStriker", 82 },
    },
    ["Best Streak"] = {
        { "CricketKing99", 18 },
        { "ViratK_Fan", 14 },
        { "SuperStriker", 11 },
        { "SpinMaster", 9 },
        { "DhoniFinisher", 8 },
    },
}

GameConfig.LEADERBOARDS = {
    { Name = "TopWins",      Title = "Top Wins",      Icon = "🏅", Position = Vector3.new(-30, 0, 45), Rotation = 30 },
    { Name = "TopRank",      Title = "Top Rank",      Icon = "⭐", Position = Vector3.new(-10, 0, 48), Rotation = 10 },
    { Name = "HighestLevel", Title = "Highest Level", Icon = "📈", Position = Vector3.new(10, 0, 48),  Rotation = -10 },
    { Name = "TopCoins",     Title = "Top Coins",     Icon = "🪙", Position = Vector3.new(30, 0, 45),  Rotation = -30 },
}

return GameConfig
