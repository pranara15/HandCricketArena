--[[
    Types.lua
    ══════════════════════════════════════════════════════════════════
    Type documentation for Hand Cricket Arena.

    Roblox Lua (Luau) supports type annotations with --!strict mode.
    This file doubles as both a runtime-importable module (returns an
    empty table) and a Luau type library — import it and use the
    exported type aliases in strict-mode scripts.

    Location in Studio: ReplicatedStorage > Shared > Types > Types
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

--!strict

local Types = {}

-- ─── Player Profile ───────────────────────────────────────────────────────────
--[[
export type FullPlayerProfile = {
    DataVersion            : number,
    UserId                 : number,
    DisplayName            : string,
    Username               : string,
    Level                  : number,
    Experience             : number,
    Coins                  : number,
    TotalMatches           : number,
    Wins                   : number,
    Losses                 : number,
    Draws                  : number,
    WinRate                : number,
    HighestScore           : number,
    HighestChase           : number,
    BestDefense            : number,
    LongestWinStreak       : number,
    CurrentWinStreak       : number,
    TotalRuns              : number,
    TotalWickets           : number,
    TotalBallsPlayed       : number,
    Achievements           : { [string]: { Unlocked: boolean, UnlockedAt: number, Progress: number } },
    DailyReward            : { LastClaimTimestamp: number, CurrentStreak: number, ClaimedToday: boolean },
    DailyMissions          : { [string]: { Id: string, Progress: number, Completed: boolean, Claimed: boolean } },
    WeeklyMissions         : { [string]: { Id: string, Progress: number, Completed: boolean, Claimed: boolean } },
    LastMissionResetDay    : number,
    LastMissionResetWeek   : number,
    OwnedCosmetics         : { [string]: boolean },
    EquippedCosmetics      : { [string]: string }, -- Category -> CosmeticId
    OwnedTitles            : { [string]: boolean },
    EquippedTitle          : string,
    OwnedNameplates        : { [string]: boolean },
    EquippedNameplate      : string,
    FavoriteCosmetics      : { [string]: boolean },
    ExpansionData          : { [string]: any },
}
]]

-- ─── Queue Station ────────────────────────────────────────────────────────────
--[[
export type QueueStation = {
    Name      : string,    -- "Casual" | "Ranked" | "Tournament"
    Position  : Vector3,
    Color     : Color3,
    GlowColor : Color3,
    Tag       : string,    -- CollectionService tag on the terminal Part
    Players   : {Player},  -- Players currently in queue (Phase 2)
    IsOpen    : boolean,
    GateModel : Model?,    -- Reference to gate Model in Workspace
}
]]

-- ─── NPC Definition ───────────────────────────────────────────────────────────
--[[
export type NPCDefinition = {
    Name       : string,
    Type       : string,     -- Enums.NPCType value
    Position   : Vector3,
    Rotation   : number,     -- Y-axis degrees
    HeadColor  : Color3,
    ShirtColor : Color3,
    HatColor   : Color3,
    Lines      : {string},   -- Speech bubble cycle
    Model      : Model?,     -- Set after spawning
}
]]

-- ─── Leaderboard Entry ────────────────────────────────────────────────────────
--[[
export type LeaderboardEntry = {
    Rank     : number,
    Username : string,
    Value    : number,
    UserId   : number,   -- For avatar thumbnail URLs
}
]]

-- ─── Interactable Definition ──────────────────────────────────────────────────
--[[
export type InteractableDefinition = {
    Tag   : string,   -- CollectionService tag
    Label : string,   -- Prompt text
    Icon  : string,   -- Emoji / icon for UI
}
]]

-- ─── Camera Waypoint ──────────────────────────────────────────────────────────
--[[
export type CameraWaypoint = {
    Position : Vector3,
    LookAt   : Vector3,
    Duration : number,
}
]]

-- ─── Lighting Preset ──────────────────────────────────────────────────────────
--[[
export type LightingPreset = {
    Ambient           : Color3,
    OutdoorAmbient    : Color3,
    Brightness        : number,
    ClockTime         : number,
    FogEnd            : number,
    FogColor          : Color3,
    ColorShift_Top    : Color3,
    ColorShift_Bottom : Color3,
}
]]

-- ─── Notification ─────────────────────────────────────────────────────────────
--[[
export type Notification = {
    Title    : string,
    Body     : string?,
    Icon     : string?,   -- Emoji
    Duration : number?,   -- Seconds to show (default 3)
    Color    : Color3?,
}
]]

-- ─── Queue Entry ──────────────────────────────────────────────────────────────
--[[
export type QueueEntry = {
    Player    : Player,  -- The queued player object
    UserId    : number,  -- Cached userId (still valid after character reloads)
    Username  : string,  -- Display name shown in match found UI
    QueueType : string,  -- Enums.QueueType value
    JoinTime  : number,  -- os.clock() when player joined queue
    MMR       : number?, -- (Ranked only) placeholder 1000 until DataStore arrives
}
]]

-- ─── Match Record ─────────────────────────────────────────────────────────────
--[[
export type MatchRecord = {
    MatchId   : string,  -- Unique ID: "M_" .. tostring(os.clock())
    Player1   : Player,
    Player2   : Player,
    QueueType : string,  -- Enums.QueueType value
    StartTime : number,  -- os.clock() when match was created
    Accepted  : { [Player]: boolean },  -- Per-player accept state
    TimerId   : thread?, -- task.delay thread for accept timeout
}
]]

-- ─── PlayerState ──────────────────────────────────────────────────────────────
--[[
export type PlayerStateValue =
    "Idle" | "ExploringLobby" | "ViewingShop" | "Practicing" |
    "InQueue" | "MatchFound" | "AcceptingMatch" | "TeleportPending" | "Disconnected"
]]

-- ─── Server Record ─────────────────────────────────────────────────────────────
--[[
export type ServerRecord = {
    ServerId   : string,  -- JobId or ReservedServerAccessCode
    ServerType : string,  -- Enums.ServerType value ("Lobby" | "Match" | "PrivateRoom" | etc)
    MatchId    : string?, -- Linked match ID
    CreatedAt  : number,  -- os.clock()
    Players    : {Player},-- Current active players in this server
    MaxCapacity: number,
}
]]

-- ─── Party Data ───────────────────────────────────────────────────────────────
--[[
export type PartyData = {
    PartyId    : string,
    Leader     : Player,
    Members    : {Player},
    CreatedAt  : number,
}
]]

-- ─── Private Room ─────────────────────────────────────────────────────────────
--[[
export type PrivateRoom = {
    RoomCode   : string,  -- e.g. "CRK123"
    Host       : Player,
    AccessCode : string?, -- ReservedServerAccessCode from TeleportService
    State      : string,  -- Enums.RoomState value
    CreatedAt  : number,
    Players    : {Player},
}
]]

-- ─── Match Feed Entry ─────────────────────────────────────────────────────────
--[[
export type MatchFeedEntry = {
    MatchId    : string,
    Player1Name: string,
    Player2Name: string,
    Score1     : number,
    Score2     : number,
    Overs      : string, -- e.g. "1.4 / 6.0"
    Status     : string, -- "In Progress" | "Innings Break" | "Finished"
    QueueType  : string,
}
]]

-- ─── Spectator Session ────────────────────────────────────────────────────────
--[[
export type SpectatorSession = {
    MatchId    : string,
    Spectators : {Player},
}
]]

-- Runtime usage: simply `require(Types)` returns this empty table.
-- Type aliases above are available to --!strict scripts automatically.
Types.__DOCUMENTATION_ONLY = true

return Types
