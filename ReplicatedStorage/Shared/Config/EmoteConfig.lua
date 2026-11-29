--[[
    EmoteConfig.lua
    ══════════════════════════════════════════════════════════════════
    Central configuration for the Emote & Quick Reaction System.
    Placed directly under ReplicatedStorage or Shared/Config.
--]]

local EmoteConfig = {}

-- ─── General Settings ─────────────────────────────────────────────────────────
EmoteConfig.SETTINGS = {
    COOLDOWN_SECONDS    = 3.0,
    DISPLAY_DURATION    = 2.5,
    MAX_DISTANCE        = 60,
    WHEEL_SLOTS         = 6,
    BUBBLE_OFFSET_Y     = 2.8,
    BUBBLE_SIZE         = Vector2.new(180, 50),
}

-- ─── Emote Catalog ────────────────────────────────────────────────────────────
EmoteConfig.EMOTES = {
    ["sixer"] = {
        Id          = "sixer",
        DisplayName = "MAXIMUM!",
        Category    = "Cricket",
        Icon        = "🏏",
        SoundId     = "rbxassetid://9114223171",
        AnimationId = "",
        Rarity      = "Common",
        Price       = 0,
        Description = "Celebrate a monster six!",
    },
    ["four"] = {
        Id          = "four",
        DisplayName = "FOUR!",
        Category    = "Cricket",
        Icon        = "⚡",
        SoundId     = "rbxassetid://9114223171",
        AnimationId = "",
        Rarity      = "Common",
        Price       = 0,
        Description = "Boundary celebration!",
    },
    ["howzat"] = {
        Id          = "howzat",
        DisplayName = "HOWZAT?!",
        Category    = "Cricket",
        Icon        = "☝️",
        SoundId     = "rbxassetid://9114223171",
        AnimationId = "",
        Rarity      = "Common",
        Price       = 0,
        Description = "Appeal for a wicket!",
    },
    ["fire"] = {
        Id          = "fire",
        DisplayName = "On Fire",
        Category    = "Reactions",
        Icon        = "🔥",
        SoundId     = "rbxassetid://9114223171",
        AnimationId = "",
        Rarity      = "Common",
        Price       = 0,
        Description = "When you're on a hot streak!",
    },
    ["mindblown"] = {
        Id          = "mindblown",
        DisplayName = "Mind Blown",
        Category    = "Reactions",
        Icon        = "🤯",
        SoundId     = "rbxassetid://9114223171",
        AnimationId = "",
        Rarity      = "Rare",
        Price       = 100,
        Description = "Unbelievable turn of events!",
    },
    ["gg"] = {
        Id          = "gg",
        DisplayName = "Good Game",
        Category    = "Sportsmanship",
        Icon        = "🤝",
        SoundId     = "rbxassetid://9114223171",
        AnimationId = "",
        Rarity      = "Common",
        Price       = 0,
        Description = "Respect to your opponent!",
    },
    ["clap"] = {
        Id          = "clap",
        DisplayName = "Applause",
        Category    = "Sportsmanship",
        Icon        = "👏",
        SoundId     = "rbxassetid://9114223171",
        AnimationId = "",
        Rarity      = "Common",
        Price       = 0,
        Description = "Applaud great play!",
    },
    ["laugh"] = {
        Id          = "laugh",
        DisplayName = "LOL",
        Category    = "Reactions",
        Icon        = "😂",
        SoundId     = "rbxassetid://9114223171",
        AnimationId = "",
        Rarity      = "Common",
        Price       = 0,
        Description = "That was hilarious!",
    },
    ["cry"] = {
        Id          = "cry",
        DisplayName = "Heartbroken",
        Category    = "Reactions",
        Icon        = "😭",
        SoundId     = "rbxassetid://9114223171",
        AnimationId = "",
        Rarity      = "Common",
        Price       = 0,
        Description = "So close yet so far...",
    },
    ["dance"] = {
        Id          = "dance",
        DisplayName = "Victory Dance",
        Category    = "Dances",
        Icon        = "🕺",
        SoundId     = "rbxassetid://9114223171",
        AnimationId = "",
        Rarity      = "Epic",
        Price       = 250,
        Description = "Dance on the pitch!",
    },
}

-- ─── Default Equipped Emotes (6 Wheel Slots) ───────────────────────────────────
EmoteConfig.DEFAULT_EQUIPPED = {
    [1] = "sixer",
    [2] = "four",
    [3] = "howzat",
    [4] = "fire",
    [5] = "gg",
    [6] = "clap",
}

function EmoteConfig.getEmote(id: string): table?
    return EmoteConfig.EMOTES[id]
end

function EmoteConfig.getAllEmotes(): table
    local list = {}
    for _, emote in pairs(EmoteConfig.EMOTES) do
        table.insert(list, emote)
    end
    return list
end

function EmoteConfig.getEmotesByCategory(category: string): table
    local list = {}
    for _, emote in pairs(EmoteConfig.EMOTES) do
        if emote.Category == category then
            table.insert(list, emote)
        end
    end
    return list
end

return EmoteConfig
