local target = game.ServerScriptService.Managers.ShopManager
if not target then
    local parent = game.ServerScriptService.Managers
    target = Instance.new("Script")
    target.Name = "ShopManager"
    target.Parent = parent
end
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
return "Synced ShopManager"
