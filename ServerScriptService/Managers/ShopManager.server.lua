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

local function getItem(itemId: string): table?
    if GameConfig.getCosmetic then
        local def = GameConfig.getCosmetic(itemId)
        if def then return def end
    end
    if GameConfig.COSMETIC_CATALOG and GameConfig.COSMETIC_CATALOG[itemId] then
        return GameConfig.COSMETIC_CATALOG[itemId]
    end
    if GameConfig.PROGRESSION and GameConfig.PROGRESSION.SHOP_ITEMS then
        for _, item in ipairs(GameConfig.PROGRESSION.SHOP_ITEMS) do
            if item.Id == itemId or item.ItemId == itemId then return item end
        end
    end
    return nil
end

function ShopManager.getCatalog(player: Player): table
    local pm = _G.ProfileManager
    local userCoins = 0
    local userOwned = {}
    local userEquipped = {}

    if pm then
        local profile = pm.getProfile(player)
        if profile then
            userCoins = profile.Coins or 0
            userOwned = profile.OwnedCosmetics or {}
            userEquipped = profile.EquippedCosmetics or {}
        end
    end

    local coinItems = {}
    if GameConfig.COSMETIC_CATALOG then
        for _, item in pairs(GameConfig.COSMETIC_CATALOG) do
            if item.IsCoinPurchasable ~= false and (item.Price or item.CoinPrice) then
                table.insert(coinItems, item)
            end
        end
    elseif GameConfig.PROGRESSION and GameConfig.PROGRESSION.SHOP_ITEMS then
        coinItems = GameConfig.PROGRESSION.SHOP_ITEMS
    end

    table.sort(coinItems, function(a, b)
        return (a.Price or a.CoinPrice or 0) < (b.Price or b.CoinPrice or 0)
    end)

    local result = {}
    for _, item in ipairs(coinItems) do
        local itemId = item.Id or item.ItemId
        local price = item.Price or item.CoinPrice or 0
        local isOwned = userOwned[itemId] == true
        local isEquipped = userEquipped[item.Category] == itemId
        table.insert(result, {
            Id          = itemId,
            ItemId      = itemId,
            Name        = item.Name,
            Category    = item.Category,
            EquipType   = item.EquipType or item.Category,
            Rarity      = item.Rarity,
            Price       = price,
            CoinPrice   = price,
            Description = item.Description,
            Icon        = item.Icon,
            Owned       = isOwned,
            Equipped    = isEquipped,
            CanAfford   = (userCoins >= price) and not isOwned,
        })
    end

    return {
        Items       = result,
        PlayerCoins = userCoins,
    }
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
    if not inv or not eco or not pm then
        warn("[ShopManager] Managers missing during purchase request.")
        return false
    end

    local profile = pm.getProfile(player)
    if not profile then return false end

    if profile.OwnedCosmetics and profile.OwnedCosmetics[itemId] then
        warn(("[ShopManager] Player %s already owns item: %s"):format(player.Name, itemId))
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        if remotes then
            local events = remotes:FindFirstChild("Events")
            if events then
                local re = events:FindFirstChild(Enums.RemoteEvent.NotifyProgression) :: RemoteEvent?
                if re then
                    re:FireClient(player, {
                        Title = "Already Owned",
                        Body  = "You already own " .. (item.Name or "this item") .. "!",
                        Icon  = "🎒",
                        Duration = 3,
                        Color = Color3.fromRGB(245, 180, 20),
                    })
                end
            end
        end
        return false
    end

    local price = item.Price or item.CoinPrice or 0
    local currentCoins = profile.Coins or 0
    if currentCoins < price then
        warn(("[ShopManager] Player %s insufficient funds (%d coins, needs %d) for %s"):format(player.Name, currentCoins, price, itemId))
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        if remotes then
            local events = remotes:FindFirstChild("Events")
            if events then
                local re = events:FindFirstChild(Enums.RemoteEvent.NotifyProgression) :: RemoteEvent?
                if re then
                    re:FireClient(player, {
                        Title = "Not Enough Coins! 🪙",
                        Body  = ("You need %d more Coins to purchase %s."):format(price - currentCoins, item.Name or "this item"),
                        Icon  = "❌",
                        Duration = 4,
                        Color = Color3.fromRGB(230, 60, 60),
                    })
                end
            end
        end
        return false
    end

    -- Deduct coins securely
    local ok = eco.deductCoins(player, price, "Shop Purchase: " .. (item.Name or itemId))
    if not ok then
        warn(("[ShopManager] EconomyManager failed to deduct %d coins for %s"):format(price, player.Name))
        return false
    end

    -- Grant item and persist profile
    inv.grantItem(player, itemId)
    pm.saveProfile(player)
    pm.pushProfileToClient(player)

    print(("[ShopManager] %s successfully purchased '%s' for %d coins."):format(player.Name, item.Name or itemId, price))

    -- Send success notification
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes then
        local events = remotes:FindFirstChild("Events")
        if events then
            local re = events:FindFirstChild(Enums.RemoteEvent.NotifyProgression) :: RemoteEvent?
            if re then
                re:FireClient(player, {
                    Title = "Item Purchased! 🎉",
                    Body  = (item.Name or "Item") .. " has been added to your inventory.",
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
