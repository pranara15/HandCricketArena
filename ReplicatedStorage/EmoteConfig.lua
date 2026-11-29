--[[
    EmoteConfig.lua
    ══════════════════════════════════════════════════════════════════
    Master configuration module for the Hand Cricket Arena Emote System.
    Placed directly under ReplicatedStorage as expected by EmoteHandler
    and EmoteController.

    Location: ReplicatedStorage > EmoteConfig
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local EmoteConfig = {}

-- ─── Configuration Settings ───────────────────────────────────────────────────
EmoteConfig.SETTINGS = {
    COOLDOWN_SECONDS      = 2.5,
    MAX_EQUIPPED_SLOTS    = 4,
    ALLOW_IN_MATCH        = true,
    ALLOW_IN_LOBBY        = true,
    CANCEL_ON_MOVE        = true,
}

-- ─── Emote Catalog ────────────────────────────────────────────────────────────
EmoteConfig.EMOTES = {
    ["wave"] = {
        Id          = "wave",
        Name        = "Friendly Wave",
        Description = "Give a friendly greeting to other players.",
        Category    = "Social",
        Rarity      = "Common",
        AnimationId = 0,
        Icon        = "👋",
        Price       = 0,
        IsDefault   = true,
    },
    ["cheer"] = {
        Id          = "cheer",
        Name        = "Crowd Cheer",
        Description = "Cheer for your team or victory!",
        Category    = "Social",
        Rarity      = "Common",
        AnimationId = 0,
        Icon        = "🙌",
        Price       = 0,
        IsDefault   = true,
    },
    ["bow"] = {
        Id          = "bow",
        Name        = "Respectful Bow",
        Description = "Show sportsmanship after a great play.",
        Category    = "Social",
        Rarity      = "Common",
        AnimationId = 0,
        Icon        = "🙇",
        Price       = 50,
        IsDefault   = true,
    },
    ["flex"] = {
        Id          = "flex",
        Name        = "Muscle Flex",
        Description = "Flex your batting strength.",
        Category    = "Celebration",
        Rarity      = "Rare",
        AnimationId = 0,
        Icon        = "💪",
        Price       = 150,
        IsDefault   = false,
    },
    ["bat_spin"] = {
        Id          = "bat_spin",
        Name        = "Bat Twirl",
        Description = "Spin your cricket bat in style.",
        Category    = "Celebration",
        Rarity      = "Rare",
        AnimationId = 0,
        Icon        = "🏏",
        Price       = 250,
        IsDefault   = false,
    },
    ["dance_victory"] = {
        Id          = "dance_victory",
        Name        = "Victory Dance",
        Description = "Celebrate a match-winning six!",
        Category    = "Celebration",
        Rarity      = "Epic",
        AnimationId = 0,
        Icon        = "🕺",
        Price       = 500,
        IsDefault   = false,
    },
    ["backflip"] = {
        Id          = "backflip",
        Name        = "Acrobatic Flip",
        Description = "Perform a clean backflip for the fans.",
        Category    = "Celebration",
        Rarity      = "Legendary",
        AnimationId = 0,
        Icon        = "🤸",
        Price       = 1200,
        IsDefault   = false,
    },
}

-- ─── Default Equipped Emote Wheel / Slots ─────────────────────────────────────
EmoteConfig.DEFAULT_EQUIPPED = {
    [1] = "wave",
    [2] = "cheer",
    [3] = "bow",
    [4] = "flex",
}

-- ─── Helper Functions ─────────────────────────────────────────────────────────

function EmoteConfig.getEmote(id: string): table?
    return EmoteConfig.EMOTES[id]
end

function EmoteConfig.getAllEmotes(): table
    local list = {}
    for _, emote in pairs(EmoteConfig.EMOTES) do
        table.insert(list, emote)
    end
    table.sort(list, function(a, b)
        return (a.Price or 0) < (b.Price or 0)
    end)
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

-- ─── Backwards Compatibility & Aliases ───────────────────────────────────────
EmoteConfig.Emotes = EmoteConfig.EMOTES
EmoteConfig.DefaultEmoteId = "wave"

-- Set Free = true for default/free emotes
for _, emote in pairs(EmoteConfig.EMOTES) do
    emote.Free = (emote.Price == 0 or emote.IsDefault == true)
end

return EmoteConfig
