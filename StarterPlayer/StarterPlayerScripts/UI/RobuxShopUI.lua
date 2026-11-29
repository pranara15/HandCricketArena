--[[
    RobuxShopUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Client-side Premium Robux shop storefront.

    TABS:
      1. Featured          — Hero bundle & top deals
      2. Bundles           — Multi-item value packages with contents breakdown
      3. Premium Cosmetics — Exclusive Robux items (show OWNED badge & preview)
      4. Gamepasses        — Permanent perks (VIP, Coin Boost, XP Boost)
      5. Coin Bundles      — Repeatable Robux → Coins purchases

    FLOW:
      • Panel opens via SignalBus: Signal.OpenRobuxShopUI
      • On open, invokes GetRobuxCatalog RemoteFunction for live data
      • Purchase button fires PromptRobuxPurchase → server prompts MarketplaceService
      • Listens to RobuxPurchaseResult for success/failure toast
      • Listens to VIPStatusUpdate for live VIP badge refresh

    ANTI-EXPLOIT NOTE:
      Clients NEVER grant themselves items. All purchases are server-authoritative.

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > RobuxShopUI
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))

local NetworkManager = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))
local SignalBus      = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local RobuxShopUI = {}

-- ─── Constants ────────────────────────────────────────────────────────────────

local RARITY_COLORS = {
    Common    = Color3.fromRGB(180, 180, 180),
    Rare      = Color3.fromRGB(60,  160, 255),
    Epic      = Color3.fromRGB(170,  60, 255),
    Legendary = Color3.fromRGB(255, 180,   0),
    Mythic    = Color3.fromRGB(255,  50, 100),
    Limited   = Color3.fromRGB(  0, 230, 200),
}

local THEME = {
    BG         = Color3.fromRGB( 12,  12,  22),
    Panel      = Color3.fromRGB( 20,  20,  38),
    Card       = Color3.fromRGB( 28,  28,  50),
    CardHover  = Color3.fromRGB( 36,  36,  64),
    Gold       = Color3.fromRGB(255, 215,   0),
    Robux      = Color3.fromRGB(  0, 200,  80),  -- Robux green accent
    Text       = Color3.fromRGB(240, 240, 255),
    Muted      = Color3.fromRGB(140, 140, 170),
    TabActive  = Color3.fromRGB( 40,  40,  75),
    TabInactive= Color3.fromRGB( 20,  20,  40),
    Border     = Color3.fromRGB( 50,  50,  90),
    Accent     = Color3.fromRGB( 80, 160, 255),
    VIP        = Color3.fromRGB(255, 215,   0),
}

local TWEEN_INFO = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

-- ─── State ────────────────────────────────────────────────────────────────────

local _screenGui: ScreenGui? = nil
local _activeTab = "Celebration"  -- "Celebration" | "Emote" | "LobbyEffect" | "Bundles" | "Gamepasses" | "CoinBundles"
local _catalog: table = { CoinBundles = {}, RobuxCosmetics = {}, Gamepasses = {}, Bundles = {} }
local _vipStatus: table = { IsVIP = false, HasCoinBoost = false, HasXPBoost = false }

-- ─── Build UI Helpers ─────────────────────────────────────────────────────────

local function make(className: string, props: table, parent: Instance?): Instance
    local inst = Instance.new(className)
    for k, v in pairs(props) do
        inst[k] = v
    end
    if parent then inst.Parent = parent end
    return inst
end

local function makePadding(parent: Instance, px: number)
    make("UIPadding", {
        PaddingTop    = UDim.new(0, px),
        PaddingBottom = UDim.new(0, px),
        PaddingLeft   = UDim.new(0, px),
        PaddingRight  = UDim.new(0, px),
    }, parent)
end

local function makeCorner(parent: Instance, r: number)
    make("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
end

local function makeStroke(parent: Instance, color: Color3, thickness: number)
    make("UIStroke", { Color = color, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end

local function tweenBgColor(frame: GuiObject, target: Color3)
    TweenService:Create(frame, TWEEN_INFO, { BackgroundColor3 = target }):Play()
end

-- ─── Card Builders ────────────────────────────────────────────────────────────

-- Coin Bundle card
local function buildCoinBundleCard(bundle: table, parent: Frame, index: number)
    local card = make("Frame", {
        Size             = UDim2.new(1, 0, 0, 88),
        BackgroundColor3 = THEME.Card,
        Name             = "BundleCard_" .. index,
    }, parent) :: Frame
    makeCorner(card, 12)
    makeStroke(card, THEME.Border, 1)

    local accent = make("Frame", {
        Size             = UDim2.new(0, 5, 1, -12),
        Position         = UDim2.new(0, 0, 0, 6),
        BackgroundColor3 = THEME.Gold,
    }, card) :: Frame
    makeCorner(accent, 4)

    make("TextLabel", {
        Size             = UDim2.new(0, 50, 1, 0),
        Position         = UDim2.new(0, 14, 0, 0),
        BackgroundTransparency = 1,
        Text             = "🪙",
        TextScaled       = true,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Gold,
    }, card)

    make("TextLabel", {
        Size             = UDim2.new(0.5, 0, 0, 26),
        Position         = UDim2.new(0, 72, 0, 16),
        BackgroundTransparency = 1,
        Text             = bundle.Name,
        TextSize         = 15,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Text,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    make("TextLabel", {
        Size             = UDim2.new(0.5, 0, 0, 20),
        Position         = UDim2.new(0, 72, 0, 42),
        BackgroundTransparency = 1,
        Text             = bundle.Label or "",
        TextSize         = 12,
        Font             = Enum.Font.Gotham,
        TextColor3       = THEME.Gold,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    local isAvailable = bundle.IsAvailable ~= false and (bundle.ProductId and bundle.ProductId ~= 0)
    local btn = make("TextButton", {
        Size             = UDim2.new(0, 115, 0, 38),
        Position         = UDim2.new(1, -125, 0.5, -19),
        BackgroundColor3 = isAvailable and THEME.Robux or Color3.fromRGB(60, 60, 80),
        Text             = isAvailable and (bundle.RobuxLabel or "R$??") or "COMING SOON",
        TextSize         = isAvailable and 14 or 11,
        Font             = Enum.Font.GothamBold,
        TextColor3       = isAvailable and Color3.new(1,1,1) or THEME.Muted,
        AutoButtonColor  = isAvailable,
        Name             = "BuyBtn",
    }, card) :: TextButton
    makeCorner(btn, 8)

    if isAvailable then
        btn.Activated:Connect(function()
            local promptRE = NetworkManager.getEvent(Enums.RemoteEvent.PromptRobuxPurchase)
            if promptRE then
                promptRE:FireServer({ Type = "CoinBundle", Index = index })
            end
        end)
    end
end

-- Premium Bundle card
local function buildBundleCard(bundle: table, parent: Frame)
    local isAvailable = bundle.IsAvailable ~= false and (bundle.ProductId and bundle.ProductId ~= 0)

    local card = make("Frame", {
        Size             = UDim2.new(1, 0, 0, 140),
        BackgroundColor3 = THEME.Card,
        Name             = "BundleCard_" .. (bundle.BundleId or "?"),
    }, parent) :: Frame
    makeCorner(card, 14)
    makeStroke(card, bundle.AllOwned and Color3.fromRGB(0, 200, 100) or THEME.Gold, bundle.AllOwned and 1.5 or 2)

    local accent = make("Frame", {
        Size             = UDim2.new(0, 6, 1, -14),
        Position         = UDim2.new(0, 0, 0, 7),
        BackgroundColor3 = THEME.Gold,
    }, card)
    makeCorner(accent, 4)

    -- Icon
    make("TextLabel", {
        Size             = UDim2.new(0, 56, 0, 56),
        Position         = UDim2.new(0, 14, 0, 14),
        BackgroundTransparency = 1,
        Text             = bundle.Icon or "🏆",
        TextScaled       = true,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Gold,
    }, card)

    -- Bundle Name & Value Tag
    make("TextLabel", {
        Size             = UDim2.new(0.55, 0, 0, 24),
        Position         = UDim2.new(0, 78, 0, 12),
        BackgroundTransparency = 1,
        Text             = bundle.Name,
        TextSize         = 16,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Text,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    make("TextLabel", {
        Size             = UDim2.new(0.55, 0, 0, 18),
        Position         = UDim2.new(0, 78, 0, 36),
        BackgroundTransparency = 1,
        Text             = ("✨ %s  ·  %s"):format(bundle.ValueLabel or "High Value", bundle.Description or ""),
        TextSize         = 11,
        Font             = Enum.Font.Gotham,
        TextColor3       = THEME.Gold,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    -- Included items preview pills
    local pills = make("Frame", {
        Size             = UDim2.new(1, -220, 0, 50),
        Position         = UDim2.new(0, 78, 0, 60),
        BackgroundTransparency = 1,
    }, card)

    local pillLayout = make("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding       = UDim.new(0, 6),
    }, pills)

    for _, it in ipairs(bundle.Items or {}) do
        local pill = make("Frame", {
            Size             = UDim2.new(0, 115, 0, 44),
            BackgroundColor3 = Color3.fromRGB(20, 20, 40),
        }, pills)
        makeCorner(pill, 6)
        makeStroke(pill, it.Owned and Color3.fromRGB(0, 200, 100) or THEME.Border, 1)

        make("TextLabel", {
            Size             = UDim2.new(1, 0, 0, 22),
            Position         = UDim2.new(0, 0, 0, 2),
            BackgroundTransparency = 1,
            Text             = (it.Icon or "🎁") .. " " .. it.Name,
            TextSize         = 9,
            Font             = Enum.Font.GothamBold,
            TextColor3       = it.Owned and Color3.fromRGB(150, 255, 180) or THEME.Text,
        }, pill)

        make("TextLabel", {
            Size             = UDim2.new(1, 0, 0, 16),
            Position         = UDim2.new(0, 0, 0, 22),
            BackgroundTransparency = 1,
            Text             = it.Owned and "✓ OWNED (👁️)" or (it.Category .. " 👁️"),
            TextSize         = 8,
            Font             = Enum.Font.Gotham,
            TextColor3       = it.Owned and Color3.fromRGB(0, 200, 100) or THEME.Gold,
        }, pill)

        local pillBtn = make("TextButton", {
            Size             = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text             = "",
            ZIndex           = 5,
        }, pill) :: TextButton
        pillBtn.Activated:Connect(function()
            local fullItem = (GameConfig.getCosmetic and GameConfig.getCosmetic(it.ItemId or it.Id)) or it
            SignalBus:Fire("PreviewCosmetic", fullItem)
        end)
    end

    -- Right Action Button
    if bundle.AllOwned then
        local badge = make("Frame", {
            Size             = UDim2.new(0, 120, 0, 40),
            Position         = UDim2.new(1, -134, 0.5, -20),
            BackgroundColor3 = Color3.fromRGB(0, 180, 80),
        }, card) :: Frame
        makeCorner(badge, 8)
        make("TextLabel", {
            Size             = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text             = "✓ ALL OWNED",
            TextSize         = 13,
            Font             = Enum.Font.GothamBold,
            TextColor3       = Color3.new(1,1,1),
        }, badge)
    elseif not isAvailable then
        local btn = make("TextButton", {
            Size             = UDim2.new(0, 120, 0, 42),
            Position         = UDim2.new(1, -134, 0.5, -21),
            BackgroundColor3 = Color3.fromRGB(60, 60, 80),
            Text             = "COMING SOON",
            TextSize         = 12,
            Font             = Enum.Font.GothamBold,
            TextColor3       = THEME.Muted,
            AutoButtonColor  = false,
        }, card) :: TextButton
        makeCorner(btn, 8)
    else
        local buyBtn = make("TextButton", {
            Size             = UDim2.new(0, 120, 0, 42),
            Position         = UDim2.new(1, -134, 0.5, -21),
            BackgroundColor3 = THEME.Robux,
            Text             = "GET: " .. (bundle.RobuxLabel or "R$???"),
            TextSize         = 14,
            Font             = Enum.Font.GothamBold,
            TextColor3       = Color3.new(1,1,1),
        }, card) :: TextButton
        makeCorner(buyBtn, 8)

        buyBtn.Activated:Connect(function()
            local promptRE = NetworkManager.getEvent(Enums.RemoteEvent.PromptRobuxPurchase)
            if promptRE then
                promptRE:FireServer({ Type = "Bundle", BundleId = bundle.BundleId })
            end
        end)
    end
end

-- Robux Cosmetic card
local function buildCosmeticCard(cosmetic: table, parent: Frame)
    local rarityColor = RARITY_COLORS[cosmetic.Rarity] or THEME.Text
    local isOwned = cosmetic.Owned == true
    local isAvailable = cosmetic.IsAvailable ~= false and (cosmetic.ProductId and cosmetic.ProductId ~= 0)

    local card = make("Frame", {
        Size             = UDim2.new(1, 0, 0, 96),
        BackgroundColor3 = THEME.Card,
        Name             = "CosmeticCard_" .. (cosmetic.ItemId or cosmetic.Id or "?"),
    }, parent) :: Frame
    makeCorner(card, 12)
    makeStroke(card, isOwned and Color3.fromRGB(0, 200, 100) or THEME.Border, isOwned and 2 or 1)

    local accent = make("Frame", {
        Size             = UDim2.new(0, 5, 1, -12),
        Position         = UDim2.new(0, 0, 0, 6),
        BackgroundColor3 = rarityColor,
    }, card)
    makeCorner(accent, 4)

    -- Icon
    make("TextLabel", {
        Size             = UDim2.new(0, 55, 0.9, 0),
        Position         = UDim2.new(0, 12, 0.05, 0),
        BackgroundTransparency = 1,
        Text             = cosmetic.Icon or "?",
        TextScaled       = true,
        Font             = Enum.Font.GothamBold,
        TextColor3       = rarityColor,
    }, card)

    -- Name
    make("TextLabel", {
        Size             = UDim2.new(0.52, 0, 0, 22),
        Position         = UDim2.new(0, 74, 0, 12),
        BackgroundTransparency = 1,
        Text             = cosmetic.Name or "?",
        TextSize         = 14,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Text,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    -- Rarity label
    make("TextLabel", {
        Size             = UDim2.new(0.52, 0, 0, 18),
        Position         = UDim2.new(0, 74, 0, 36),
        BackgroundTransparency = 1,
        Text             = (cosmetic.Rarity or "") .. " · " .. (cosmetic.Category or ""),
        TextSize         = 11,
        Font             = Enum.Font.Gotham,
        TextColor3       = rarityColor,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    -- Description
    make("TextLabel", {
        Size             = UDim2.new(0.52, 0, 0, 24),
        Position         = UDim2.new(0, 74, 0, 56),
        BackgroundTransparency = 1,
        Text             = cosmetic.Description or "",
        TextSize         = 10,
        Font             = Enum.Font.Gotham,
        TextColor3       = THEME.Muted,
        TextXAlignment   = Enum.TextXAlignment.Left,
        TextWrapped      = true,
    }, card)

    -- Right side: Owned badge OR Buy & Preview buttons
    if isOwned then
        local badge = make("Frame", {
            Size             = UDim2.new(0, 100, 0, 34),
            Position         = UDim2.new(1, -112, 0.5, -17),
            BackgroundColor3 = Color3.fromRGB(0, 180, 80),
        }, card) :: Frame
        makeCorner(badge, 8)
        make("TextLabel", {
            Size             = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text             = "✓ OWNED",
            TextSize         = 13,
            Font             = Enum.Font.GothamBold,
            TextColor3       = Color3.new(1,1,1),
        }, badge)
    else
        local prevBtn = make("TextButton", {
            Size             = UDim2.new(0, 60, 0, 36),
            Position         = UDim2.new(1, -178, 0.5, -18),
            BackgroundColor3 = Color3.fromRGB(40, 50, 85),
            Text             = "👁️",
            TextSize         = 14,
            Font             = Enum.Font.GothamBold,
            TextColor3       = Color3.new(1,1,1),
        }, card) :: TextButton
        makeCorner(prevBtn, 8)
        prevBtn.Activated:Connect(function()
            SignalBus:Fire("PreviewCosmetic", cosmetic)
        end)

        if not isAvailable then
            local btn = make("TextButton", {
                Size             = UDim2.new(0, 100, 0, 36),
                Position         = UDim2.new(1, -112, 0.5, -18),
                BackgroundColor3 = Color3.fromRGB(60, 60, 80),
                Text             = "COMING SOON",
                TextSize         = 10,
                Font             = Enum.Font.GothamBold,
                TextColor3       = THEME.Muted,
                AutoButtonColor  = false,
            }, card) :: TextButton
            makeCorner(btn, 8)
        else
            local btn = make("TextButton", {
                Size             = UDim2.new(0, 100, 0, 36),
                Position         = UDim2.new(1, -112, 0.5, -18),
                BackgroundColor3 = THEME.Robux,
                Text             = cosmetic.RobuxLabel or "Buy 💠",
                TextSize         = 13,
                Font             = Enum.Font.GothamBold,
                TextColor3       = Color3.new(1,1,1),
            }, card) :: TextButton
            makeCorner(btn, 8)

            btn.Activated:Connect(function()
                local promptRE = NetworkManager.getEvent(Enums.RemoteEvent.PromptRobuxPurchase)
                if promptRE then
                    promptRE:FireServer({ Type = "Cosmetic", ItemId = cosmetic.ItemId or cosmetic.Id })
                end
            end)
        end
    end
end

-- Gamepass card
local function buildGamepassCard(pass: table, parent: Frame)
    local isActive = pass.Active == true
    local isAvailable = pass.IsAvailable ~= false and (pass.PassId and pass.PassId ~= 0)

    local card = make("Frame", {
        Size             = UDim2.new(1, 0, 0, 90),
        BackgroundColor3 = THEME.Card,
        Name             = "PassCard_" .. (pass.Perk or "?"),
    }, parent) :: Frame
    makeCorner(card, 12)
    makeStroke(card, isActive and THEME.VIP or THEME.Border, isActive and 2 or 1)

    local accentColor = isActive and THEME.VIP or THEME.Accent
    local accent = make("Frame", {
        Size             = UDim2.new(0, 5, 1, -12),
        Position         = UDim2.new(0, 0, 0, 6),
        BackgroundColor3 = accentColor,
    }, card)
    makeCorner(accent, 4)

    make("TextLabel", {
        Size             = UDim2.new(0, 50, 1, 0),
        Position         = UDim2.new(0, 14, 0, 0),
        BackgroundTransparency = 1,
        Text             = pass.Icon or "⭐",
        TextScaled       = true,
        Font             = Enum.Font.GothamBold,
        TextColor3       = accentColor,
    }, card)

    make("TextLabel", {
        Size             = UDim2.new(0.5, 0, 0, 24),
        Position         = UDim2.new(0, 72, 0, 14),
        BackgroundTransparency = 1,
        Text             = pass.Name or "?",
        TextSize         = 14,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Text,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, card)

    make("TextLabel", {
        Size             = UDim2.new(0.5, 0, 0, 32),
        Position         = UDim2.new(0, 72, 0, 40),
        BackgroundTransparency = 1,
        Text             = pass.Label or "",
        TextSize         = 11,
        Font             = Enum.Font.Gotham,
        TextColor3       = THEME.Muted,
        TextXAlignment   = Enum.TextXAlignment.Left,
        TextWrapped      = true,
    }, card)

    if isActive then
        local badge = make("Frame", {
            Size             = UDim2.new(0, 105, 0, 34),
            Position         = UDim2.new(1, -117, 0.5, -17),
            BackgroundColor3 = THEME.VIP,
        }, card) :: Frame
        makeCorner(badge, 8)
        make("TextLabel", {
            Size             = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text             = "✓ ACTIVE",
            TextSize         = 13,
            Font             = Enum.Font.GothamBold,
            TextColor3       = Color3.fromRGB(12, 12, 22),
        }, badge)
    elseif not isAvailable then
        local btn = make("TextButton", {
            Size             = UDim2.new(0, 105, 0, 36),
            Position         = UDim2.new(1, -117, 0.5, -18),
            BackgroundColor3 = Color3.fromRGB(60, 60, 80),
            Text             = "COMING SOON",
            TextSize         = 11,
            Font             = Enum.Font.GothamBold,
            TextColor3       = THEME.Muted,
            AutoButtonColor  = false,
        }, card) :: TextButton
        makeCorner(btn, 8)
    else
        local btn = make("TextButton", {
            Size             = UDim2.new(0, 105, 0, 36),
            Position         = UDim2.new(1, -117, 0.5, -18),
            BackgroundColor3 = THEME.Robux,
            Text             = pass.Label or "Get Pass",
            TextSize         = 13,
            Font             = Enum.Font.GothamBold,
            TextColor3       = Color3.new(1,1,1),
        }, card) :: TextButton
        makeCorner(btn, 8)

        btn.Activated:Connect(function()
            local promptRE = NetworkManager.getEvent(Enums.RemoteEvent.PromptRobuxPurchase)
            if promptRE then
                promptRE:FireServer({ Type = "Gamepass", Perk = pass.Perk })
            end
        end)
    end
end

local function populateTab(contentFrame: ScrollingFrame, tabName: string)
    clearChildren(contentFrame, { "UIListLayout", "UIPadding" })

    if tabName == "Celebration" or tabName == "Emote" or tabName == "LobbyEffect" then
        for _, cosmetic in ipairs(_catalog.RobuxCosmetics or {}) do
            if cosmetic.Category == tabName then
                buildCosmeticCard(cosmetic, contentFrame)
            end
        end

    elseif tabName == "Bundles" then
        for _, b in ipairs(_catalog.Bundles or {}) do
            buildBundleCard(b, contentFrame)
        end

    elseif tabName == "Gamepasses" then
        for _, pass in ipairs(_catalog.Gamepasses or {}) do
            buildGamepassCard(pass, contentFrame)
        end

    elseif tabName == "CoinBundles" then
        for i, bundle in ipairs(_catalog.CoinBundles or {}) do
            buildCoinBundleCard(bundle, contentFrame, i)
        end
    else
        -- Fallback all cosmetics
        for _, cosmetic in ipairs(_catalog.RobuxCosmetics or {}) do
            buildCosmeticCard(cosmetic, contentFrame)
        end
    end
end

-- ─── Tab Switching ────────────────────────────────────────────────────────────

local _tabButtons: { [string]: TextButton } = {}
local _contentFrame: ScrollingFrame? = nil

local function switchTab(tabName: string)
    _activeTab = tabName
    for name, btn in pairs(_tabButtons) do
        btn.BackgroundColor3 = (name == tabName) and THEME.TabActive or THEME.TabInactive
    end
    if _contentFrame then
        populateTab(_contentFrame, tabName)
    end
end

-- ─── ScreenGui Construction ───────────────────────────────────────────────────

local function buildScreenGui(): ScreenGui
    local sg = Instance.new("ScreenGui")
    sg.Name                  = "RobuxShopUI"
    sg.ResetOnSpawn          = false
    sg.ZIndexBehavior        = Enum.ZIndexBehavior.Sibling
    sg.IgnoreGuiInset        = true
    sg.DisplayOrder          = 50
    sg.Enabled               = false
    sg.Parent                = PlayerGui

    -- Dim background
    local dim = make("Frame", {
        Size             = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.5,
        Name             = "Dim",
        ZIndex           = 1,
    }, sg)

    local dimBtn = make("TextButton", {
        Size             = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text             = "",
        ZIndex           = 1,
        Name             = "DimButton",
    }, dim)
    dimBtn.Activated:Connect(function() RobuxShopUI.close() end)

    -- Main panel
    local panel = make("Frame", {
        Size             = UDim2.new(0, 740, 0, 580),
        Position         = UDim2.new(0.5, -370, 0.5, -290),
        BackgroundColor3 = THEME.Panel,
        Name             = "Panel",
        ZIndex           = 2,
    }, sg) :: Frame
    makeCorner(panel, 18)
    makeStroke(panel, THEME.Border, 1.5)

    -- Header
    local header = make("Frame", {
        Size             = UDim2.new(1, 0, 0, 56),
        BackgroundColor3 = THEME.BG,
        Name             = "Header",
    }, panel) :: Frame
    makeCorner(header, 18)

    make("TextLabel", {
        Size             = UDim2.new(1, -120, 1, 0),
        Position         = UDim2.new(0, 20, 0, 0),
        BackgroundTransparency = 1,
        Text             = "💎  PREMIUM ROBUX STORE",
        TextSize         = 20,
        Font             = Enum.Font.GothamBold,
        TextColor3       = THEME.Gold,
        TextXAlignment   = Enum.TextXAlignment.Left,
    }, header)

    local closeBtn = make("TextButton", {
        Size             = UDim2.new(0, 38, 0, 38),
        Position         = UDim2.new(1, -48, 0.5, -19),
        BackgroundColor3 = Color3.fromRGB(60, 30, 30),
        Text             = "✕",
        TextSize         = 18,
        Font             = Enum.Font.GothamBold,
        TextColor3       = Color3.fromRGB(255, 100, 100),
        Name             = "CloseBtn",
    }, header) :: TextButton
    makeCorner(closeBtn, 10)
    closeBtn.Activated:Connect(function() RobuxShopUI.close() end)

    -- Tab Bar (5 Tabs)
    local tabBar = make("Frame", {
        Size             = UDim2.new(1, -32, 0, 38),
        Position         = UDim2.new(0, 16, 0, 58),
        BackgroundTransparency = 1,
        Name             = "TabBar",
    }, panel) :: Frame

    local tabLayout = make("UIListLayout", {
        FillDirection  = Enum.FillDirection.Horizontal,
        SortOrder      = Enum.SortOrder.LayoutOrder,
        Padding        = UDim.new(0, 6),
    }, tabBar)

    local TABS = {
        { Id = "Celebration", Label = "🎆  Effects",      Order = 1 },
        { Id = "Emote",       Label = "🤸  Emotes",       Order = 2 },
        { Id = "LobbyEffect", Label = "✨  Player FX",    Order = 3 },
        { Id = "Bundles",     Label = "🎁  Bundles",      Order = 4 },
        { Id = "Gamepasses",  Label = "👑  Gamepasses",   Order = 5 },
        { Id = "CoinBundles", Label = "🪙  Coins",        Order = 6 },
    }

    for _, tab in ipairs(TABS) do
        local btn = make("TextButton", {
            Size             = UDim2.new(1 / #TABS, -5, 1, 0),
            BackgroundColor3 = tab.Id == _activeTab and THEME.TabActive or THEME.TabInactive,
            Text             = tab.Label,
            TextSize         = 12,
            Font             = Enum.Font.GothamBold,
            TextColor3       = THEME.Text,
            Name             = "Tab_" .. tab.Id,
            LayoutOrder      = tab.Order,
        }, tabBar) :: TextButton
        makeCorner(btn, 8)
        makeStroke(btn, THEME.Border, 1)
        _tabButtons[tab.Id] = btn

        btn.Activated:Connect(function() switchTab(tab.Id) end)
    end

    -- Scrollable content area
    local scrollFrame = make("ScrollingFrame", {
        Size                  = UDim2.new(1, -32, 1, -114),
        Position              = UDim2.new(0, 16, 0, 106),
        BackgroundTransparency= 1,
        ScrollBarThickness    = 5,
        ScrollBarImageColor3  = THEME.Gold,
        CanvasSize            = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize   = Enum.AutomaticSize.Y,
        Name                  = "ContentFrame",
    }, panel) :: ScrollingFrame

    local listLayout = make("UIListLayout", {
        SortOrder   = Enum.SortOrder.LayoutOrder,
        Padding     = UDim.new(0, 8),
        FillDirection = Enum.FillDirection.Vertical,
    }, scrollFrame)
    makePadding(scrollFrame, 6)

    _contentFrame = scrollFrame

    return sg
end

-- ─── Toast Notification ───────────────────────────────────────────────────────

local function showToast(message: string, success: boolean)
    local sg = _screenGui
    if not sg then return end

    local toastColor = success and Color3.fromRGB(0, 180, 80) or Color3.fromRGB(220, 60, 60)

    local toast = make("Frame", {
        Size             = UDim2.new(0, 360, 0, 50),
        Position         = UDim2.new(0.5, -180, 0, -60),
        BackgroundColor3 = toastColor,
        Name             = "Toast",
        ZIndex           = 10,
    }, sg) :: Frame
    makeCorner(toast, 12)
    make("TextLabel", {
        Size             = UDim2.new(1, -20, 1, 0),
        Position         = UDim2.new(0, 10, 0, 0),
        BackgroundTransparency = 1,
        Text             = message,
        TextSize         = 13,
        Font             = Enum.Font.GothamBold,
        TextColor3       = Color3.new(1,1,1),
        TextWrapped      = true,
        ZIndex           = 11,
    }, toast)

    TweenService:Create(toast, TweenInfo.new(0.3, Enum.EasingStyle.Back), {
        Position = UDim2.new(0.5, -180, 0, 20)
    }):Play()

    task.delay(3, function()
        if toast.Parent then
            TweenService:Create(toast, TweenInfo.new(0.25), {
                Position = UDim2.new(0.5, -180, 0, -60)
            }):Play()
            task.delay(0.3, function() toast:Destroy() end)
        end
    end)
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function RobuxShopUI.open()
    local ShopUIModule = require(script.Parent:WaitForChild("ShopUI"))
    ShopUIModule.open("Robux")
end

function RobuxShopUI.close()
    local ShopUIModule = require(script.Parent:WaitForChild("ShopUI"))
    ShopUIModule.close()
end

function RobuxShopUI.init()
    SignalBus:Connect(Enums.Signal.OpenRobuxShopUI, function()
        RobuxShopUI.open()
    end)
    SignalBus:Connect("OpenRobuxShopUI", function()
        RobuxShopUI.open()
    end)

    local resultRE = NetworkManager.getEvent(Enums.RemoteEvent.RobuxPurchaseResult)
    if resultRE then
        resultRE.OnClientEvent:Connect(function(data: table)
            if type(data) == "table" then
                showToast(
                    data.Message or (data.Success and "Purchase successful! 🎉" or "Purchase failed."),
                    data.Success == true
                )
                if _screenGui and _screenGui.Enabled then
                    task.spawn(function()
                        local catalogRF = NetworkManager.getFunction(Enums.RemoteFunction.GetRobuxCatalog)
                        if catalogRF then
                            local ok, result = pcall(function() return catalogRF:InvokeServer() end)
                            if ok and type(result) == "table" then
                                _catalog = result
                                if _contentFrame then
                                    populateTab(_contentFrame, _activeTab)
                                end
                            end
                        end
                    end)
                end
            end
        end)
    end

    local vipRE = NetworkManager.getEvent(Enums.RemoteEvent.VIPStatusUpdate)
    if vipRE then
        vipRE.OnClientEvent:Connect(function(data: table)
            if type(data) == "table" then
                _vipStatus = data
                if _screenGui and _screenGui.Enabled and _activeTab == "Gamepasses" and _contentFrame then
                    task.spawn(function()
                        local catalogRF = NetworkManager.getFunction(Enums.RemoteFunction.GetRobuxCatalog)
                        if catalogRF then
                            local ok, result = pcall(function() return catalogRF:InvokeServer() end)
                            if ok and type(result) == "table" then
                                _catalog = result
                                populateTab(_contentFrame, "Gamepasses")
                            end
                        end
                    end)
                end
            end
        end)
    end
end

return RobuxShopUI
