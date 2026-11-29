game.ReplicatedStorage.Shared.Config.GameConfig.Source = [====[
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

game.ReplicatedStorage.Shared.Constants.Enums.Source = [====[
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

return "Config and Enums synced successfully"
