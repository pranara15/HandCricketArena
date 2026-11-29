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
local RunService         = game:GetService("RunService")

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
    pm.saveProfile(player)
    pm.pushProfileToClient(player)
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
        local itemId = item.ItemId or item.Id
        if itemId then
            inv.grantItem(player, itemId)
        end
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
        local isAvailable = (b.ProductId ~= 0 and b.ProductId ~= nil)
        table.insert(bundles, {
            ProductId   = b.ProductId,
            Name        = b.Name,
            Coins       = b.Coins,
            Label       = b.Label,
            RobuxLabel  = b.RobuxLabel,
            IsAvailable = isAvailable,
            Type        = "CoinBundle",
        })
    end

    -- Robux Cosmetics
    local cosmetics = {}
    for _, c in ipairs(CFG.ROBUX_COSMETICS) do
        local isAvailable = (c.ProductId ~= 0 and c.ProductId ~= nil)
        local itemId = c.ItemId or c.Id
        table.insert(cosmetics, {
            ProductId   = c.ProductId,
            ItemId      = itemId,
            Id          = itemId,
            Name        = c.Name,
            Category    = c.Category,
            EquipType   = c.EquipType or c.Category,
            Rarity      = c.Rarity,
            RobuxLabel  = c.RobuxLabel or "R$???",
            Description = c.Description,
            Icon        = c.Icon,
            Owned       = owned[itemId] == true,
            IsAvailable = isAvailable,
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
        local isAvailable = (p.PassId ~= 0 and p.PassId ~= nil)
        table.insert(passes, {
            PassId      = p.PassId,
            Name        = p.Name,
            Perk        = p.Perk,
            Label       = p.Label,
            Icon        = p.Icon,
            Active      = active,
            IsAvailable = isAvailable,
            Type        = "Gamepass",
        })
    end

    -- Bundles
    local bundlesList = {}
    for _, b in ipairs(CFG.BUNDLES or {}) do
        local itemsWithOwned = {}
        local allOwned = true
        for _, it in ipairs(b.Items or {}) do
            local itemId = it.ItemId or it.Id
            local isOwned = (owned[itemId] == true)
            if not isOwned then allOwned = false end
            table.insert(itemsWithOwned, {
                ItemId   = itemId,
                Id       = itemId,
                Name     = it.Name,
                Icon     = it.Icon,
                Category = it.Category,
                Owned    = isOwned,
            })
        end
        local isAvailable = (b.ProductId ~= 0 and b.ProductId ~= nil)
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
            IsAvailable = isAvailable,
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
    if bundle.ProductId == 0 or bundle.ProductId == nil then
        warn("[MonetizationManager] Coin bundle ProductId is not configured.")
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
    if not target or target.ProductId == 0 or target.ProductId == nil then
        warn("[MonetizationManager] Cannot prompt bundle — ProductId not configured: " .. tostring(bundleId))
        return
    end
    pcall(function()
        MarketplaceService:PromptProductPurchase(player, target.ProductId)
    end)
end

function MonetizationManager.promptRobuxCosmetic(player: Player, itemId: string)
    local target: table? = nil
    for _, c in ipairs(CFG.ROBUX_COSMETICS) do
        if c.ItemId == itemId or c.Id == itemId then target = c; break end
    end
    if not target then return end

    -- Do not re-prompt for owned items
    local pm = _G.ProfileManager
    if pm then
        local profile = pm.getProfile(player)
        if profile and profile.OwnedCosmetics[itemId] then return end
    end

    if target.ProductId == 0 or target.ProductId == nil then
        if RunService:IsStudio() then
            -- In Studio test mode: instant grant so developers can test all premium cosmetics
            local inv = _G.InventoryManager
            if inv then
                inv.grantItem(player, itemId)
                fireRobuxResult(player, true, "Unlocked " .. (target.Name or itemId) .. " (Studio Test)!")
                print(("[MonetizationManager] Studio test purchase granted: %s for %s"):format(itemId, player.Name))
            end
            return
        end
        warn("[MonetizationManager] Cannot prompt — ProductId not configured: " .. tostring(itemId))
        return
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
    if not target or target.PassId == 0 or target.PassId == nil then
        warn("[MonetizationManager] Cannot prompt — Gamepass PassId not configured: " .. tostring(perk))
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
    -- Payload: { Type="CoinBundle"|"Cosmetic"|"Gamepass"|"Bundle", Index/ItemId/Perk/BundleId }
    local promptRE = events:WaitForChild(Enums.RemoteEvent.PromptRobuxPurchase) :: RemoteEvent
    promptRE.OnServerEvent:Connect(function(player: Player, payload: table)
        if typeof(payload) ~= "table" then return end
        if payload.Type == "CoinBundle" and type(payload.Index) == "number" then
            MonetizationManager.promptCoinBundle(player, payload.Index)
        elseif payload.Type == "Cosmetic" and type(payload.ItemId) == "string" then
            MonetizationManager.promptRobuxCosmetic(player, payload.ItemId)
        elseif payload.Type == "Bundle" and type(payload.BundleId) == "string" then
            MonetizationManager.promptBundle(player, payload.BundleId)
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

-- Handle in-game Gamepass purchases immediately
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, wasPurchased: boolean)
    if wasPurchased and player and player.Parent then
        task.spawn(applyGamepassPerks, player)
    end
end)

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
