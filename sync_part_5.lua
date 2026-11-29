local target = game.ServerScriptService.Managers.InventoryManager
if not target then
    local parent = game.ServerScriptService.Managers
    target = Instance.new("Script")
    target.Name = "InventoryManager"
    target.Parent = parent
end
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
return "Synced InventoryManager"
