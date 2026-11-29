--[[
    ShopUI.lua
    ══════════════════════════════════════════════════════════════════
    UNIFIED MEGA STOREFRONT:
      Combines both the Coin Cosmetic Shop and the Premium Robux Store
      into a single, seamless, high-tier Arena Superstore.

    FEATURES:
      • Instant Rendering: Immediate local catalog population so shop is never blank.
      • Dual Master Mode: 🪙 COIN COSMETIC SHOP & 💎 PREMIUM ROBUX STORE.
      • Categorized Filtering: Bats, Balls, FX, Emotes, Titles, Frames, Auras.
      • Premium Sections: Featured Deals, Value Bundles, Gamepasses/VIP, Robux Cosmetics, Coin Packs.
      • Real-time wallet & VIP status sync with live toasts and preview modal.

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

-- ─── State ────────────────────────────────────────────────────────────────────
local _screenGui: ScreenGui? = nil
local _mainFrame: Frame?     = nil
local _gridFrame: ScrollingFrame? = nil
local _subTabBar: Frame?     = nil
local _coinsPillLbl: TextLabel? = nil
local _vipPillLbl: TextLabel?   = nil

local _masterMode = "Coins"        -- "Coins" | "Robux"
local _coinCategory = "All"        -- "All" | "CricketBat" | "BallSkin" | "Celebration" | "Emote" | "Title" | "Nameplate" | "LobbyEffect"
local _robuxCategory = "Featured"  -- "Featured" | "Bundles" | "Gamepasses" | "PremiumCosmetics" | "CoinBundles"
local _vipStatus: table = { IsVIP = false, HasCoinBoost = false, HasXPBoost = false }
local _playerCoins: number = 0

-- ─── Fallback Catalog Generators ──────────────────────────────────────────────
local function getLocalCoinCatalog(): { table }
    local items = {}
    if GameConfig.COSMETIC_CATALOG then
        for _, item in pairs(GameConfig.COSMETIC_CATALOG) do
            if item.IsCoinPurchasable ~= false and (item.Price or item.CoinPrice) then
                local price = item.Price or item.CoinPrice or 100
                table.insert(items, {
                    Id          = item.Id or item.ItemId,
                    ItemId      = item.Id or item.ItemId,
                    Name        = item.Name,
                    Category    = item.Category or "CricketBat",
                    EquipType   = item.EquipType or item.Category or "CricketBat",
                    Rarity      = item.Rarity or "Common",
                    Price       = price,
                    CoinPrice   = price,
                    Description = item.Description or "",
                    Icon        = item.Icon or "🏏",
                    Owned       = false,
                    Equipped    = false,
                    CanAfford   = ((_playerCoins or 0) >= price),
                })
            end
        end
        table.sort(items, function(a, b) return (a.Price or 0) < (b.Price or 0) end)
    end
    return items
end

local function getLocalRobuxCatalog(): table
    local cfg = GameConfig.MONETIZATION or {}
    return {
        CoinBundles    = cfg.COIN_BUNDLES or {},
        RobuxCosmetics = cfg.ROBUX_COSMETICS or {},
        Gamepasses     = cfg.GAMEPASSES or {},
        Bundles        = cfg.BUNDLES or {},
    }
end

local _coinCatalog: { table } = getLocalCoinCatalog()
local _robuxCatalog: table = getLocalRobuxCatalog()

-- ─── Styling Constants ────────────────────────────────────────────────────────
local GOLD       = Color3.fromRGB(255, 215, 0)
local ROBUX_GRN  = Color3.fromRGB(0, 215, 100)
local CYAN_NEON  = Color3.fromRGB(0, 230, 255)
local DARK       = Color3.fromRGB(10, 14, 28)
local NAVY       = Color3.fromRGB(16, 24, 48)
local CARD_BG    = Color3.fromRGB(22, 32, 60)
local CARD_HOVER = Color3.fromRGB(30, 44, 82)
local WHITE      = Color3.fromRGB(240, 245, 255)
local GREY       = Color3.fromRGB(150, 165, 190)
local GREEN      = Color3.fromRGB(40, 190, 90)
local RED        = Color3.fromRGB(225, 55, 65)

local RARITY_COLORS = {
    Common    = Color3.fromRGB(180, 180, 180),
    Rare      = Color3.fromRGB(60, 160, 255),
    Epic      = Color3.fromRGB(175, 65, 255),
    Legendary = Color3.fromRGB(255, 185, 0),
    Mythic    = Color3.fromRGB(255, 45, 110),
    Limited   = Color3.fromRGB(0, 240, 210),
}

-- ─── UI Factory Helpers ───────────────────────────────────────────────────────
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

local function button(parent, name, text, size, pos, bgColor, textColor, textSize)
    local b = Instance.new("TextButton")
    b.Name = name; b.Size = size; b.Position = pos or UDim2.new()
    b.Text = text; b.BackgroundColor3 = bgColor or NAVY
    b.TextColor3 = textColor or WHITE; b.TextSize = textSize or 13
    b.Font = Enum.Font.GothamBold; b.BorderSizePixel = 0
    b.AutoButtonColor = false; b.Parent = parent; return b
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
    local toast = frame(_screenGui, "ShopToast", UDim2.new(0, 380, 0, 48), UDim2.new(0.5, -190, 0, 24),
        isSuccess and GREEN or RED, 0)
    toast.ZIndex = 50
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

-- ─── Purchase Confirmation Modal (Coins) ──────────────────────────────────────
local function showPurchaseConfirmation(item: table, onConfirm: () -> ())
    if not _screenGui then return end

    local price = item.Price or item.CoinPrice or 0
    local canAfford = (_playerCoins >= price)

    local modal = frame(_screenGui, "ConfirmModal", UDim2.new(0, 360, 0, 200), UDim2.new(0.5, -180, 0.5, -100), DARK, 0.05)
    modal.ZIndex = 40
    corner(modal, 16)
    stroke(modal, canAfford and GOLD or Color3.fromRGB(180, 50, 50), 2.5)
    TweenUtil.play(modal, "Spring", {
        Size = UDim2.new(0, 420, 0, 240),
        Position = UDim2.new(0.5, -210, 0.5, -120),
    }, 0.3)

    label(modal, "Title", "CONFIRM PURCHASE", UDim2.new(1, 0, 0, 36), UDim2.new(0, 0, 0, 14), canAfford and GOLD or Color3.fromRGB(255, 100, 100), 18)
    label(modal, "ItemName", (item.Icon or "📦") .. "  " .. item.Name, UDim2.new(1, -20, 0, 28), UDim2.new(0, 10, 0, 56), WHITE, 16)
    
    local questionText = canAfford and ("Purchase this item for %d Coins?"):format(price) 
        or ("Not enough coins! Needs %d Coins (You have %d)"):format(price, _playerCoins)
    label(modal, "Question", questionText, UDim2.new(1, -20, 0, 24), UDim2.new(0, 10, 0, 92), canAfford and GREY or Color3.fromRGB(255, 120, 120), 13)

    local function dismissModal(cb: (() -> ())?)
        TweenUtil.play(modal, "Smooth", {
            Size = UDim2.new(0, 360, 0, 200),
            Position = UDim2.new(0.5, -180, 0.5, -100),
            BackgroundTransparency = 1,
        }, 0.2)
        task.delay(0.2, function()
            modal:Destroy()
            if cb then cb() end
        end)
    end

    local buyBtn = button(modal, "ConfirmBuyBtn", canAfford and "BUY 🪙" or "CANNOT AFFORD", UDim2.new(0, 160, 0, 42), UDim2.new(0.5, -170, 1, -60),
        canAfford and GOLD or Color3.fromRGB(70, 40, 40), canAfford and DARK or Color3.fromRGB(200, 180, 180), 14)
    corner(buyBtn, 10)
    buyBtn.Activated:Connect(function()
        if not canAfford then
            showToast("Not enough Coins for this item!", false)
            return
        end
        dismissModal(onConfirm)
    end)

    local cancelBtn = button(modal, "CancelBuyBtn", "CANCEL", UDim2.new(0, 160, 0, 42), UDim2.new(0.5, 10, 1, -60), Color3.fromRGB(50, 55, 80), WHITE, 15)
    corner(cancelBtn, 10)
    cancelBtn.Activated:Connect(function()
        dismissModal()
    end)
end

-- ─── Item Detail & Preview Modal (Coins) ──────────────────────────────────────
local function showItemDetailModal(item: table)
    if not _screenGui then return end

    local rCol = RARITY_COLORS[item.Rarity] or GOLD
    local detail = frame(_screenGui, "ItemDetailModal", UDim2.new(0, 400, 0, 310), UDim2.new(0.5, -200, 0.5, -155), DARK, 0.05)
    detail.ZIndex = 40
    corner(detail, 18)
    stroke(detail, rCol, 2)
    TweenUtil.play(detail, "Spring", {
        Size = UDim2.new(0, 460, 0, 360),
        Position = UDim2.new(0.5, -230, 0.5, -180),
    }, 0.3)

    local function dismissDetail(cb: (() -> ())?)
        TweenUtil.play(detail, "Smooth", {
            Size = UDim2.new(0, 400, 0, 310),
            Position = UDim2.new(0.5, -200, 0.5, -155),
            BackgroundTransparency = 1,
        }, 0.2)
        task.delay(0.2, function()
            detail:Destroy()
            if cb then cb() end
        end)
    end

    local closeBtn = button(detail, "CloseBtn", "✕", UDim2.new(0, 34, 0, 34), UDim2.new(1, -42, 0, 10), Color3.fromRGB(35, 40, 70), GOLD, 18)
    corner(closeBtn, 10)
    closeBtn.Activated:Connect(function() dismissDetail() end)

    label(detail, "Icon", item.Icon or "📦", UDim2.new(1, 0, 0, 55), UDim2.new(0, 0, 0, 20), WHITE, 48)
    label(detail, "Name", item.Name, UDim2.new(1, -40, 0, 26), UDim2.new(0, 20, 0, 80), WHITE, 18)
    label(detail, "Rarity", (item.Rarity or "Common") .. " · " .. (item.Category or "Cosmetic"),
        UDim2.new(1, -40, 0, 20), UDim2.new(0, 20, 0, 108), rCol, 13)

    local descBox = frame(detail, "DescBox", UDim2.new(1, -40, 0, 70), UDim2.new(0, 20, 0, 138), NAVY, 0.4)
    corner(descBox, 10)
    local descLbl = label(descBox, "Desc", item.Description or "Exclusive cricket cosmetic.",
        UDim2.new(1, -16, 1, -16), UDim2.new(0, 8, 0, 8), GREY, 12)
    descLbl.TextWrapped = true

    local actionY = 230
    local prevBtn = button(detail, "PreviewBtn", "PREVIEW 👁️", UDim2.new(0, 190, 0, 44), UDim2.new(0, 20, 0, actionY), Color3.fromRGB(40, 60, 110), WHITE, 14)
    corner(prevBtn, 10)
    prevBtn.Activated:Connect(function()
        showToast("Previewing " .. item.Name, true)
        SignalBus:Fire("PreviewCosmetic", item)
    end)

    local mainActionBtn = button(detail, "MainActionBtn", "", UDim2.new(0, 210, 0, 44), UDim2.new(1, -230, 0, actionY), GREEN, WHITE, 14)
    corner(mainActionBtn, 10)

    if item.Owned then
        if item.Equipped then
            mainActionBtn.Text = "EQUIPPED ✓"
            mainActionBtn.TextColor3 = DARK
            mainActionBtn.BackgroundColor3 = GOLD
            mainActionBtn.Activated:Connect(function()
                local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                Net.fireServer(Enums.RemoteEvent.UnequipItem, { Category = item.Category })
                dismissDetail(function()
                    ShopUI.fetchAndRefresh()
                end)
            end)
        else
            mainActionBtn.Text = "EQUIP"
            mainActionBtn.TextColor3 = WHITE
            mainActionBtn.BackgroundColor3 = GREEN
            mainActionBtn.Activated:Connect(function()
                local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                Net.fireServer(Enums.RemoteEvent.EquipItem, { ItemId = item.Id or item.ItemId })
                dismissDetail(function()
                    ShopUI.fetchAndRefresh()
                end)
            end)
        end
    else
        local price = item.Price or item.CoinPrice or 0
        local canAfford = (_playerCoins >= price)
        mainActionBtn.Text = canAfford and ("BUY: 🪙 " .. tostring(price)) or ("NEED: 🪙 " .. tostring(price))
        mainActionBtn.TextColor3 = canAfford and DARK or Color3.fromRGB(220, 180, 180)
        mainActionBtn.BackgroundColor3 = canAfford and GOLD or Color3.fromRGB(75, 55, 35)
        mainActionBtn.Activated:Connect(function()
            if canAfford then
                showPurchaseConfirmation(item, function()
                    local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                    local targetId = item.Id or item.ItemId
                    Net.fireServer(Enums.RemoteEvent.PurchaseItem, { ItemId = targetId })
                    dismissDetail(function()
                        task.delay(0.4, ShopUI.fetchAndRefresh)
                    end)
                end)
            else
                TweenUtil.shake(mainActionBtn, 6)
                showToast(("Not enough Coins! You need 🪙 %d more."):format(price - _playerCoins), false)
            end
        end)
    end
end

-- ─── Prompt Server Robux Purchase ─────────────────────────────────────────────
local function promptRobuxPurchase(payload: table)
    local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local promptRE = Net.getEvent(Enums.RemoteEvent.PromptRobuxPurchase)
    if promptRE then
        promptRE:FireServer(payload)
    end
end

-- ─── Build Screen Frame ───────────────────────────────────────────────────────
local function buildScreen()
    if _screenGui then return end

    _screenGui = Instance.new("ScreenGui")
    _screenGui.Name = "ShopGui"
    _screenGui.ResetOnSpawn = false
    _screenGui.DisplayOrder = 50
    _screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    _screenGui.Enabled = false
    _screenGui.Parent = PlayerGui

    -- Dim Backdrop
    local backdrop = Instance.new("TextButton")
    backdrop.Name = "Backdrop"
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
    backdrop.BackgroundTransparency = 0.55
    backdrop.Text = ""
    backdrop.AutoButtonColor = false
    backdrop.BorderSizePixel = 0
    backdrop.ZIndex = 1
    backdrop.Parent = _screenGui
    backdrop.Activated:Connect(function() ShopUI.close() end)

    -- Main Container Frame
    local main = frame(_screenGui, "MainFrame", UDim2.new(0, 840, 0, 580), UDim2.new(0.5, -420, 0.5, -290), DARK, 0.05)
    main.Active = true
    main.ZIndex = 2
    corner(main, 20)
    stroke(main, GOLD, 2.2)
    _mainFrame = main

    -- ── Top Header Bar ────────────────────────────────────────────────────────
    local header = frame(main, "Header", UDim2.new(1, 0, 0, 54), UDim2.new(0, 0, 0, 0), NAVY, 0)
    corner(header, 20)

    label(header, "Title", "🛍️  ARENA SUPERSTORE", UDim2.new(0, 240, 1, 0), UDim2.new(0, 20, 0, 0), GOLD, 20, Enum.TextXAlignment.Left)

    -- Inventory Shortcut Button
    local invBtn = button(header, "InvBtn", "🎒 INVENTORY", UDim2.new(0, 110, 0, 32), UDim2.new(1, -400, 0.5, -16), Color3.fromRGB(30, 45, 85), GOLD, 11)
    corner(invBtn, 16)
    stroke(invBtn, GOLD, 1.2)
    invBtn.Activated:Connect(function()
        ShopUI.close()
        SignalBus:Fire(Enums.Signal.OpenInventoryUI)
    end)

    -- Coins Pill in Header
    local coinPill = frame(header, "CoinPill", UDim2.new(0, 120, 0, 32), UDim2.new(1, -280, 0.5, -16), Color3.fromRGB(24, 34, 64), 0)
    corner(coinPill, 16)
    stroke(coinPill, GOLD, 1.2)
    _coinsPillLbl = label(coinPill, "CoinsLbl", "🪙 " .. tostring(_playerCoins), UDim2.new(1, 0, 1, 0), UDim2.new(), GOLD, 13)

    -- VIP Status Pill in Header
    local vipPill = frame(header, "VIPPill", UDim2.new(0, 105, 0, 32), UDim2.new(1, -152, 0.5, -16), Color3.fromRGB(35, 25, 60), 0)
    corner(vipPill, 16)
    stroke(vipPill, Color3.fromRGB(200, 140, 255), 1.2)
    _vipPillLbl = label(vipPill, "VIPLbl", _vipStatus.IsVIP and "⭐ VIP" or "⭐ STANDARD", UDim2.new(1, 0, 1, 0), UDim2.new(), Color3.fromRGB(220, 180, 255), 11)

    -- Close Button
    local closeBtn = button(header, "CloseBtn", "✕", UDim2.new(0, 36, 0, 36), UDim2.new(1, -44, 0.5, -18), Color3.fromRGB(40, 50, 80), GOLD, 18)
    corner(closeBtn, 18)
    closeBtn.Activated:Connect(function() ShopUI.close() end)

    -- ── Master Mode Switcher (Coin Shop vs Premium Robux Store) ────────────────
    local masterBar = frame(main, "MasterSwitcher", UDim2.new(1, -32, 0, 42), UDim2.new(0, 16, 0, 60), Color3.fromRGB(12, 18, 38), 0.2)
    corner(masterBar, 10)

    local coinModeBtn = button(masterBar, "Mode_Coins", "🪙  COIN COSMETIC SHOP", UDim2.new(0.5, -4, 1, -4), UDim2.new(0, 2, 0, 2), GOLD, DARK, 14)
    corner(coinModeBtn, 8)

    local robuxModeBtn = button(masterBar, "Mode_Robux", "💎  PREMIUM ROBUX STORE", UDim2.new(0.5, -4, 1, -4), UDim2.new(0.5, 2, 0, 2), Color3.fromRGB(20, 30, 60), WHITE, 14)
    corner(robuxModeBtn, 8)

    local function updateMasterButtons()
        if _masterMode == "Coins" then
            coinModeBtn.BackgroundColor3 = GOLD
            coinModeBtn.TextColor3 = DARK
            robuxModeBtn.BackgroundColor3 = Color3.fromRGB(20, 30, 60)
            robuxModeBtn.TextColor3 = WHITE
        else
            coinModeBtn.BackgroundColor3 = Color3.fromRGB(20, 30, 60)
            coinModeBtn.TextColor3 = WHITE
            robuxModeBtn.BackgroundColor3 = ROBUX_GRN
            robuxModeBtn.TextColor3 = Color3.fromRGB(4, 20, 10)
        end
    end

    coinModeBtn.Activated:Connect(function()
        _masterMode = "Coins"
        updateMasterButtons()
        ShopUI.buildSubTabBar()
        ShopUI.refreshGrid()
    end)

    robuxModeBtn.Activated:Connect(function()
        _masterMode = "Robux"
        updateMasterButtons()
        ShopUI.buildSubTabBar()
        ShopUI.refreshGrid()
    end)

    -- ── Secondary Sub-Category Tab Bar ─────────────────────────────────────────
    local subBar = frame(main, "SubTabBar", UDim2.new(1, -32, 0, 34), UDim2.new(0, 16, 0, 108), NAVY, 0.4)
    corner(subBar, 8)
    _subTabBar = subBar

    -- ── Item Scrolling Grid ────────────────────────────────────────────────────
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "ItemGrid"
    scroll.Size = UDim2.new(1, -32, 0, 416)
    scroll.Position = UDim2.new(0, 16, 0, 148)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 6
    scroll.ScrollBarImageColor3 = GOLD
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.Parent = main
    _gridFrame = scroll

    updateMasterButtons()
    ShopUI.buildSubTabBar()
    ShopUI.refreshGrid()
end

-- ─── Dedicated Value Bundle Detail Modal ───────────────────────────────────────
local function showBundleDetailModal(bundle: table)
    if not _screenGui then return end
    local existing = _screenGui:FindFirstChild("BundleDetailModal")
    if existing then existing:Destroy() end

    local detail = frame(_screenGui, "BundleDetailModal", UDim2.new(0, 580, 0, 500), UDim2.new(0.5, -290, 0.5, -250), DARK, 0.0)
    detail.ZIndex = 50
    detail.Active = true
    corner(detail, 18)
    stroke(detail, GOLD, 2)

    local function dismissBundleDetail(cb)
        TweenUtil.play(detail, "Smooth", {
            Size = UDim2.new(0, 500, 0, 420),
            Position = UDim2.new(0.5, -250, 0.5, -210),
            BackgroundTransparency = 1,
        }, 0.18)
        task.delay(0.18, function()
            detail:Destroy()
            if cb then cb() end
        end)
    end

    local closeBtn = button(detail, "CloseBtn", "✕", UDim2.new(0, 34, 0, 34), UDim2.new(1, -42, 0, 10), Color3.fromRGB(35, 40, 70), GOLD, 18)
    closeBtn.ZIndex = 52
    corner(closeBtn, 10)
    closeBtn.Activated:Connect(function() dismissBundleDetail() end)

    label(detail, "Icon", bundle.Icon or "🎁", UDim2.new(0, 50, 0, 45), UDim2.new(0, 20, 0, 15), GOLD, 36)
    label(detail, "Title", bundle.Name or "Value Bundle", UDim2.new(1, -120, 0, 26), UDim2.new(0, 75, 0, 14), GOLD, 18, Enum.TextXAlignment.Left)
    label(detail, "Desc", bundle.Description or "Exclusive value package", UDim2.new(1, -120, 0, 18), UDim2.new(0, 75, 0, 40), GREY, 12, Enum.TextXAlignment.Left)
    if bundle.ValueLabel and bundle.ValueLabel ~= "" then
        label(detail, "ValBadge", "✨ " .. bundle.ValueLabel, UDim2.new(1, -120, 0, 18), UDim2.new(0, 75, 0, 58), CYAN_NEON, 12, Enum.TextXAlignment.Left)
    end

    label(detail, "SecTitle", "INCLUDED PRODUCTS (" .. tostring(#(bundle.Items or {})) .. " Items):", UDim2.new(1, -40, 0, 20), UDim2.new(0, 20, 0, 85), WHITE, 13, Enum.TextXAlignment.Left)

    local itemScroll = Instance.new("ScrollingFrame")
    itemScroll.Name = "IncludedItemsScroll"
    itemScroll.Size = UDim2.new(1, -40, 0, 310)
    itemScroll.Position = UDim2.new(0, 20, 0, 110)
    itemScroll.BackgroundTransparency = 1
    itemScroll.ScrollBarThickness = 6
    itemScroll.ScrollBarImageColor3 = GOLD
    itemScroll.ZIndex = 51
    itemScroll.Parent = detail

    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 8)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = itemScroll

    for _, it in ipairs(bundle.Items or {}) do
        local fullItem = (GameConfig.getCosmetic and GameConfig.getCosmetic(it.ItemId or it.Id)) or it
        local rCol = RARITY_COLORS[fullItem.Rarity] or GOLD

        local card = frame(itemScroll, "ItemCard_" .. (it.ItemId or "?"), UDim2.new(1, -6, 0, 56), UDim2.new(), CARD_BG, 0)
        card.ZIndex = 52
        corner(card, 10)
        stroke(card, rCol, 1.2)

        label(card, "Icon", fullItem.Icon or it.Icon or "📦", UDim2.new(0, 40, 1, 0), UDim2.new(0, 8, 0, 0), WHITE, 26)
        label(card, "Name", fullItem.Name or it.Name or "Cosmetic", UDim2.new(0.55, 0, 0, 20), UDim2.new(0, 52, 0, 8), WHITE, 14, Enum.TextXAlignment.Left)
        label(card, "RarityCat", (fullItem.Rarity or "Exclusive") .. " · " .. (fullItem.Category or it.Category or "Cosmetic"),
            UDim2.new(0.55, 0, 0, 16), UDim2.new(0, 52, 0, 28), rCol, 11, Enum.TextXAlignment.Left)

        local prevBtn = button(card, "PrevBtn", "PREVIEW 👁️", UDim2.new(0, 110, 0, 34), UDim2.new(1, -120, 0.5, -17), Color3.fromRGB(35, 55, 100), WHITE, 12)
        prevBtn.ZIndex = 53
        corner(prevBtn, 8)
        prevBtn.Activated:Connect(function()
            SignalBus:Fire("PreviewCosmetic", fullItem)
        end)
    end

    itemScroll.CanvasSize = UDim2.new(0, 0, 0, #(bundle.Items or {}) * 64 + 15)

    -- Bottom Bar: Price and Buy Button
    local btmBar = frame(detail, "BtmBar", UDim2.new(1, -40, 0, 52), UDim2.new(0, 20, 1, -62), Color3.fromRGB(15, 20, 40), 0)
    btmBar.ZIndex = 52
    corner(btmBar, 10)

    local priceText = bundle.RobuxLabel or "R$ ???"
    label(btmBar, "PriceLbl", "Price: " .. priceText, UDim2.new(0.4, 0, 1, 0), UDim2.new(0, 15, 0, 0), ROBUX_GRN, 16, Enum.TextXAlignment.Left)

    local buyBtn = button(btmBar, "BuyBtn", "BUY BUNDLE 🛒", UDim2.new(0, 170, 0, 40), UDim2.new(1, -180, 0.5, -20), ROBUX_GRN, Color3.fromRGB(4, 25, 10), 14)
    buyBtn.ZIndex = 53
    corner(buyBtn, 8)
    buyBtn.Activated:Connect(function()
        showPurchaseConfirmation({ Name = bundle.Name, Price = priceText, Icon = bundle.Icon }, function()
            promptRobuxPurchase({ Type = "Bundle", BundleId = bundle.BundleId })
            dismissBundleDetail()
        end)
    end)
end

-- ─── Build Sub Tab Bar ────────────────────────────────────────────────────────
function ShopUI.buildSubTabBar()
    if not _subTabBar then return end
    _subTabBar:ClearAllChildren()

    if _masterMode == "Coins" then
        -- Normal Coin Shop Sub-Tabs (Effects removed)
        local categories = { "All", "CricketBat", "BallSkin", "Emote", "Title", "Nameplate" }
        local catNames   = { "All", "Bats 🏏", "Balls 🔴", "Emotes 🤸", "Titles 👑", "Borders 🖼️" }
        local tabW = 1 / #categories

        for i, cat in ipairs(categories) do
            local isSel = (_coinCategory == cat)
            local btn = button(_subTabBar, "Tab_" .. cat, catNames[i],
                UDim2.new(tabW, -4, 1, -4), UDim2.new((i - 1) * tabW, 2, 0, 2),
                isSel and Color3.fromRGB(45, 60, 110) or Color3.fromRGB(18, 24, 48),
                isSel and GOLD or WHITE, 11)
            corner(btn, 6)
            btn.Activated:Connect(function()
                _coinCategory = cat
                ShopUI.buildSubTabBar()
                ShopUI.refreshGrid()
            end)
        end
    else
        -- Robux Store Sub-Tabs (Featured Bundles removed; Value Bundles have dedicated section)
        local categories = { "All", "Celebration", "Emote", "LobbyEffect", "Bundles", "Gamepasses", "CoinBundles" }
        local catNames   = { "All", "Effects 🎆", "Emotes 🤸", "Player FX ✨", "Value Bundles 🎁", "Gamepasses 👑", "Coin Packs 🪙" }
        local tabW = 1 / #categories

        for i, cat in ipairs(categories) do
            local isSel = (_robuxCategory == cat)
            local btn = button(_subTabBar, "Tab_" .. cat, catNames[i],
                UDim2.new(tabW, -4, 1, -4), UDim2.new((i - 1) * tabW, 2, 0, 2),
                isSel and Color3.fromRGB(15, 80, 45) or Color3.fromRGB(18, 24, 48),
                isSel and ROBUX_GRN or WHITE, 11)
            corner(btn, 6)
            btn.Activated:Connect(function()
                _robuxCategory = cat
                ShopUI.buildSubTabBar()
                ShopUI.refreshGrid()
            end)
        end
    end
end

-- ─── Refresh Grid (Renders Coins or Robux Content) ────────────────────────────
function ShopUI.refreshGrid()
    if not _gridFrame then return end
    _gridFrame:ClearAllChildren()

    if _masterMode == "Coins" then
        -- ── 1. COIN COSMETICS GRID ────────────────────────────────────────────
        local layout = Instance.new("UIGridLayout")
        layout.CellSize = UDim2.new(0, 252, 0, 192)
        layout.CellPadding = UDim2.new(0, 12, 0, 12)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = _gridFrame

        local filtered = {}
        for _, it in ipairs(_coinCatalog) do
            if _coinCategory == "All" or it.Category == _coinCategory then
                table.insert(filtered, it)
            end
        end

        local rows = math.ceil(#filtered / 3)
        _gridFrame.CanvasSize = UDim2.new(0, 0, 0, math.max(430, rows * 206 + 20))

        for _, item in ipairs(filtered) do
            local rCol = RARITY_COLORS[item.Rarity] or GOLD
            local card = frame(_gridFrame, "Card_" .. (item.Id or item.ItemId or "?"), UDim2.new(1, 0, 1, 0), UDim2.new(), CARD_BG, 0)
            corner(card, 14)
            stroke(card, item.Owned and (item.Equipped and GOLD or GREEN) or rCol, item.Equipped and 2 or 1.2)

            -- Icon & Rarity Tag
            label(card, "Icon", item.Icon or "📦", UDim2.new(1, 0, 0, 52), UDim2.new(0, 0, 0, 12), WHITE, 42)
            label(card, "Name", item.Name or "Item", UDim2.new(1, -16, 0, 22), UDim2.new(0, 8, 0, 68), WHITE, 14)
            label(card, "Rarity", (item.Rarity or "Common") .. " · " .. (item.Category or "Cosmetic"), UDim2.new(1, -16, 0, 18), UDim2.new(0, 8, 0, 92), rCol, 11)

            -- Bottom Action / Price Bar
            local priceBar = frame(card, "PriceBar", UDim2.new(1, -16, 0, 36), UDim2.new(0, 8, 1, -44), Color3.fromRGB(12, 18, 36), 0)
            corner(priceBar, 8)

            local price = item.Price or item.CoinPrice or 0
            local canAfford = (_playerCoins >= price) and not item.Owned
            local statusText = item.Owned and (item.Equipped and "EQUIPPED" or "OWNED") or ("🪙 " .. tostring(price))
            local statusCol  = item.Owned and (item.Equipped and GOLD or GREEN) or (canAfford and GOLD or GREY)
            label(priceBar, "PriceLbl", statusText, UDim2.new(0.48, 0, 1, 0), UDim2.new(0, 6, 0, 0), statusCol, 12, Enum.TextXAlignment.Left)

            local prevBtn = button(priceBar, "PrevBtn", "👁️", UDim2.new(0.22, 0, 1, -6), UDim2.new(0.50, 0, 0, 3), Color3.fromRGB(30, 45, 80), WHITE, 11)
            corner(prevBtn, 6)
            prevBtn.Activated:Connect(function()
                SignalBus:Fire("PreviewCosmetic", item)
            end)

            local btnText = item.Owned and (item.Equipped and "EQUIPPED" or "EQUIP") or (canAfford and "BUY" or "VIEW")
            local btnColor = item.Owned and (item.Equipped and GOLD or GREEN) or (canAfford and Color3.fromRGB(35, 75, 120) or Color3.fromRGB(50, 50, 70))
            local inspectBtn = button(priceBar, "InspectBtn", btnText, UDim2.new(0.24, 0, 1, -6), UDim2.new(0.74, 0, 0, 3), btnColor, WHITE, 11)
            corner(inspectBtn, 6)
            inspectBtn.Activated:Connect(function()
                showItemDetailModal(item)
            end)
        end

    else
        -- ── 2. PREMIUM ROBUX STORE CONTENT ────────────────────────────────────
        local listLayout = Instance.new("UIListLayout")
        listLayout.Padding = UDim.new(0, 12)
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Parent = _gridFrame

        if _robuxCategory == "Bundles" then
            local bundles = _robuxCatalog.Bundles or {}
            for i, b in ipairs(bundles) do
                local card = frame(_gridFrame, "BundleCard_" .. i, UDim2.new(1, -8, 0, 126), UDim2.new(), CARD_BG, 0)
                corner(card, 14)
                stroke(card, GOLD, 1.5)

                label(card, "Icon", b.Icon or "🎁", UDim2.new(0, 60, 1, 0), UDim2.new(0, 10, 0, 0), GOLD, 40)
                label(card, "Title", b.Name or "Bundle", UDim2.new(0.55, 0, 0, 24), UDim2.new(0, 75, 0, 14), WHITE, 16, Enum.TextXAlignment.Left)
                label(card, "Desc", b.Description or "", UDim2.new(0.55, 0, 0, 20), UDim2.new(0, 75, 0, 40), GREY, 12, Enum.TextXAlignment.Left)
                label(card, "Val", "✨ " .. (b.ValueLabel or "Best Value!"), UDim2.new(0.55, 0, 0, 20), UDim2.new(0, 75, 0, 64), CYAN_NEON, 12, Enum.TextXAlignment.Left)

                local viewBtn = button(card, "ViewBtn", "INSPECT 📦", UDim2.new(0, 105, 0, 38), UDim2.new(1, -245, 0.5, -19), Color3.fromRGB(35, 55, 100), WHITE, 12)
                corner(viewBtn, 8)
                viewBtn.Activated:Connect(function()
                    showBundleDetailModal(b)
                end)

                local buyBtn = button(card, "BuyBtn", b.RobuxLabel or "R$ ???", UDim2.new(0, 120, 0, 38), UDim2.new(1, -132, 0.5, -19), ROBUX_GRN, Color3.fromRGB(4, 25, 10), 15)
                corner(buyBtn, 8)
                buyBtn.Activated:Connect(function()
                    showBundleDetailModal(b)
                end)
            end
            _gridFrame.CanvasSize = UDim2.new(0, 0, 0, #bundles * 138 + 20)

        elseif _robuxCategory == "Gamepasses" then
            local passes = _robuxCatalog.Gamepasses or {}
            for i, p in ipairs(passes) do
                local card = frame(_gridFrame, "PassCard_" .. i, UDim2.new(1, -8, 0, 95), UDim2.new(), CARD_BG, 0)
                corner(card, 14)
                stroke(card, p.Active and GREEN or Color3.fromRGB(100, 130, 200), 1.5)

                label(card, "Icon", p.Icon or "⚡", UDim2.new(0, 55, 1, 0), UDim2.new(0, 10, 0, 0), GOLD, 34)
                label(card, "Title", p.Name or "Gamepass", UDim2.new(0.55, 0, 0, 22), UDim2.new(0, 70, 0, 14), WHITE, 15, Enum.TextXAlignment.Left)
                label(card, "Desc", p.Label or "Permanent pass perk", UDim2.new(0.55, 0, 0, 20), UDim2.new(0, 70, 0, 38), GREY, 12, Enum.TextXAlignment.Left)

                local isOwned = p.Active == true
                local buyBtn = button(card, "BuyBtn", isOwned and "ACTIVE ✓" or "UNLOCK", UDim2.new(0, 125, 0, 38), UDim2.new(1, -140, 0.5, -19), isOwned and GREEN or ROBUX_GRN, isOwned and WHITE or Color3.fromRGB(4, 25, 10), 14)
                corner(buyBtn, 8)
                if not isOwned then
                    buyBtn.Activated:Connect(function()
                        promptRobuxPurchase({ Type = "Gamepass", Perk = p.Perk })
                    end)
                end
            end
            _gridFrame.CanvasSize = UDim2.new(0, 0, 0, #passes * 110 + 20)

        elseif _robuxCategory == "CoinBundles" then
            local bundles = _robuxCatalog.CoinBundles or {}
            for i, cb in ipairs(bundles) do
                local card = frame(_gridFrame, "CoinBundleCard_" .. i, UDim2.new(1, -8, 0, 85), UDim2.new(), CARD_BG, 0)
                corner(card, 14)
                stroke(card, GOLD, 1.2)

                label(card, "Icon", "🪙", UDim2.new(0, 50, 1, 0), UDim2.new(0, 10, 0, 0), GOLD, 34)
                label(card, "Title", cb.Name or "Coin Pack", UDim2.new(0.55, 0, 0, 22), UDim2.new(0, 65, 0, 14), GOLD, 16, Enum.TextXAlignment.Left)
                label(card, "Desc", cb.Label or "Instant coins added to your balance", UDim2.new(0.55, 0, 0, 20), UDim2.new(0, 65, 0, 38), WHITE, 12, Enum.TextXAlignment.Left)

                local buyBtn = button(card, "BuyBtn", cb.RobuxLabel or "R$ ???", UDim2.new(0, 120, 0, 38), UDim2.new(1, -135, 0.5, -19), ROBUX_GRN, Color3.fromRGB(4, 25, 10), 15)
                corner(buyBtn, 8)
                buyBtn.Activated:Connect(function()
                    promptRobuxPurchase({ Type = "CoinBundle", Index = i })
                end)
            end
            _gridFrame.CanvasSize = UDim2.new(0, 0, 0, #bundles * 100 + 20)

        else
            -- Robux Cosmetics (Celebrations, Emotes, LobbyEffects, All)
            local cosmetics = _robuxCatalog.RobuxCosmetics or {}
            local filtered = {}
            for _, c in ipairs(cosmetics) do
                if _robuxCategory == "All" or c.Category == _robuxCategory then
                    table.insert(filtered, c)
                end
            end

            for i, c in ipairs(filtered) do
                local rCol = RARITY_COLORS[c.Rarity] or GOLD
                local card = frame(_gridFrame, "CosmeticCard_" .. i, UDim2.new(1, -8, 0, 95), UDim2.new(), CARD_BG, 0)
                corner(card, 14)
                stroke(card, c.Owned and GREEN or rCol, 1.5)

                label(card, "Icon", c.Icon or "✨", UDim2.new(0, 55, 1, 0), UDim2.new(0, 10, 0, 0), WHITE, 34)
                label(card, "Title", c.Name or "Cosmetic", UDim2.new(0.48, 0, 0, 22), UDim2.new(0, 70, 0, 14), WHITE, 15, Enum.TextXAlignment.Left)
                label(card, "Desc", (c.Rarity or "Legendary") .. " · " .. (c.Description or ""), UDim2.new(0.48, 0, 0, 20), UDim2.new(0, 70, 0, 38), rCol, 12, Enum.TextXAlignment.Left)

                local prevBtn = button(card, "PrevBtn", "PREVIEW 👁️", UDim2.new(0, 105, 0, 38), UDim2.new(1, -245, 0.5, -19), Color3.fromRGB(35, 55, 100), WHITE, 12)
                corner(prevBtn, 8)
                prevBtn.Activated:Connect(function()
                    SignalBus:Fire("PreviewCosmetic", c)
                end)

                local isOwned = c.Owned == true
                local buyBtn = button(card, "BuyBtn", isOwned and "OWNED ✓" or (c.RobuxLabel or "R$ ???"), UDim2.new(0, 120, 0, 38), UDim2.new(1, -132, 0.5, -19), isOwned and GREEN or ROBUX_GRN, isOwned and WHITE or Color3.fromRGB(4, 25, 10), 14)
                corner(buyBtn, 8)
                if not isOwned then
                    buyBtn.Activated:Connect(function()
                        promptRobuxPurchase({ Type = "Cosmetic", ItemId = c.ItemId or c.Id })
                    end)
                end
            end
            _gridFrame.CanvasSize = UDim2.new(0, 0, 0, #filtered * 110 + 20)
        end
    end
end

-- ─── Fetch and Refresh Live Catalogs ──────────────────────────────────────────
function ShopUI.fetchAndRefresh()
    local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))

    -- 1. Fetch Coin Shop Catalog (handles both array and dictionary return types)
    local okCoin, coinData = Net.invokeServer(Enums.RemoteFunction.GetShopCatalog)
    if okCoin and type(coinData) == "table" then
        if coinData.Items and type(coinData.Items) == "table" then
            _coinCatalog = coinData.Items
            _playerCoins = coinData.PlayerCoins or _playerCoins
        elseif #coinData > 0 then
            _coinCatalog = coinData
        end
    end

    -- Fallback to local catalog if server returned empty
    if #_coinCatalog == 0 then
        _coinCatalog = getLocalCoinCatalog()
    end

    -- 2. Fetch Robux Catalog
    local okRobux, robuxData = Net.invokeServer(Enums.RemoteFunction.GetRobuxCatalog)
    if okRobux and type(robuxData) == "table" then
        _robuxCatalog = robuxData
    else
        _robuxCatalog = getLocalRobuxCatalog()
    end

    -- 3. Fetch VIP Status
    local okVip, vipData = Net.invokeServer(Enums.RemoteFunction.GetVIPStatus)
    if okVip and type(vipData) == "table" then
        _vipStatus = vipData
    end

    -- Update Header Pills
    if _coinsPillLbl then
        _coinsPillLbl.Text = "🪙 " .. tostring(_playerCoins)
    end
    if _vipPillLbl then
        _vipPillLbl.Text = _vipStatus.IsVIP and "⭐ VIP MEMBER" or "⭐ STANDARD"
        _vipPillLbl.TextColor3 = _vipStatus.IsVIP and GOLD or Color3.fromRGB(220, 180, 255)
    end

    ShopUI.refreshGrid()
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function ShopUI.init()
    buildScreen()

    SignalBus:Connect(Enums.Signal.OpenShopUI, function()
        ShopUI.open("Coins")
    end)
    SignalBus:Connect("OpenShopUI", function()
        ShopUI.open("Coins")
    end)
    SignalBus:Connect(Enums.Signal.OpenRobuxShopUI, function()
        ShopUI.open("Robux")
    end)
    SignalBus:Connect("OpenRobuxShopUI", function()
        ShopUI.open("Robux")
    end)

    SignalBus:Connect(Enums.Signal.ProfileDataUpdated, function(profile)
        if profile and profile.Coins then
            _playerCoins = profile.Coins
            if _coinsPillLbl then _coinsPillLbl.Text = "🪙 " .. tostring(_playerCoins) end
        end
    end)
    SignalBus:Connect("ProfileUpdated", function(profile)
        if profile and profile.Coins then
            _playerCoins = profile.Coins
            if _coinsPillLbl then _coinsPillLbl.Text = "🪙 " .. tostring(_playerCoins) end
        end
        ShopUI.fetchAndRefresh()
    end)

    -- Listen for Robux purchase result
    local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local resultRE = Net.getEvent(Enums.RemoteEvent.RobuxPurchaseResult)
    if resultRE then
        resultRE.OnClientEvent:Connect(function(res)
            if res and res.Message then
                showToast(res.Message, res.Success == true)
                task.delay(0.5, ShopUI.fetchAndRefresh)
            end
        end)
    end

    print("[ShopUI] Unified Mega Storefront initialized.")
end

function ShopUI.open(targetMode: string?)
    buildScreen()
    if targetMode == "Robux" then
        _masterMode = "Robux"
    elseif targetMode == "Coins" then
        _masterMode = "Coins"
    end

    if _screenGui and _mainFrame then
        _screenGui.Enabled = true
        local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
        if backdrop then
            backdrop.BackgroundTransparency = 1
            TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 0.55 }, 0.25)
        end

        _mainFrame.Size = UDim2.new(0, 780, 0, 540)
        _mainFrame.Position = UDim2.new(0.5, -390, 0.5, -270)
        _mainFrame.BackgroundTransparency = 0.05
        TweenUtil.play(_mainFrame, "Spring", {
            Size = UDim2.new(0, 840, 0, 580),
            Position = UDim2.new(0.5, -420, 0.5, -290),
        }, 0.35)

        ShopUI.buildSubTabBar()
        ShopUI.refreshGrid()
        task.spawn(ShopUI.fetchAndRefresh)
    end
end

function ShopUI.close()
    if _screenGui and _mainFrame then
        local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
        if backdrop then
            TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 1 }, 0.2)
        end
        TweenUtil.play(_mainFrame, "Smooth", {
            Size = UDim2.new(0, 780, 0, 540),
            Position = UDim2.new(0.5, -390, 0.5, -270),
            BackgroundTransparency = 0.8,
        }, 0.2)
        task.delay(0.2, function()
            if _screenGui then _screenGui.Enabled = false end
        end)
    end
end

return ShopUI
