--[[
    InventoryUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Full player inventory management & cosmetic equip UI.

    RESPONSIBILITIES:
      • Displays player's owned cosmetics across ALL catalogs
        (Coin Shop, Robux Store, Bundles, Lucky Spin, Daily Rewards)
      • Filter by categories (Bats, Balls, FX, Emotes, Titles, Frames, Auras)
      • Server-authoritative Equip & Unequip actions
      • Cosmetic preview capability
      • Real-time synchronization on inventory changes

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > InventoryUI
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

local InventoryUI = {}
local _initialized = false
local _screenGui: ScreenGui? = nil
local _mainFrame: Frame?     = nil
local _gridFrame: ScrollingFrame? = nil
local _selectedCategory = "All"
local _inventoryData = {
    Owned = {
        ["bat_classic_willow"] = true,
        ["ball_red_classic"] = true,
        ["emote_wave"] = true,
        ["title_rookie"] = true,
    },
    Equipped = {
        ["CricketBat"] = "bat_classic_willow",
        ["BallSkin"] = "ball_red_classic",
        ["Emote"] = "emote_wave",
        ["Title"] = "title_rookie",
    },
    Favorites = {},
    ItemDetails = {}
}

-- ─── UI Factory Helpers ───────────────────────────────────────────────────────
local GOLD  = Color3.fromRGB(255, 215, 0)
local DARK  = Color3.fromRGB(10, 14, 30)
local NAVY  = Color3.fromRGB(16, 24, 52)
local WHITE = Color3.fromRGB(240, 240, 240)
local GREY  = Color3.fromRGB(160, 165, 185)
local GREEN = Color3.fromRGB(40, 180, 80)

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

local function corner(parent, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = parent; return c
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke"); s.Color = color or GOLD; s.Thickness = thickness or 1.5; s.Parent = parent; return s
end

-- ─── Build Screen ─────────────────────────────────────────────────────────────
local function buildScreen()
    if _screenGui then return end

    _screenGui = Instance.new("ScreenGui")
    _screenGui.Name = "InventoryGui"
    _screenGui.ResetOnSpawn = false
    _screenGui.DisplayOrder = 50
    _screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    _screenGui.Enabled = false
    _screenGui.Parent = PlayerGui

    -- Backdrop (Dim overlay - clicking outside closes)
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
    backdrop.Activated:Connect(function()
        InventoryUI.close()
    end)

    -- Main Container (ZIndex = 2, Active = true absorbs clicks)
    local main = frame(_screenGui, "MainFrame", UDim2.new(0, 780, 0, 560), UDim2.new(0.5, -390, 0.5, -280), DARK, 0.05)
    main.Active = true
    main.ZIndex = 2
    corner(main, 18)
    stroke(main, GOLD, 2)
    _mainFrame = main

    -- Header
    label(main, "Title", "🎒  COSMETIC INVENTORY", UDim2.new(0, 320, 0, 40), UDim2.new(0, 20, 0, 10), GOLD, 22, Enum.TextXAlignment.Left)

    -- Shortcut Button to Shop
    local shopBtn = Instance.new("TextButton")
    shopBtn.Name = "ShopBtn"
    shopBtn.Size = UDim2.new(0, 120, 0, 32)
    shopBtn.Position = UDim2.new(1, -175, 0, 14)
    shopBtn.Text = "🛍️ SHOP"
    shopBtn.TextColor3 = GOLD
    shopBtn.TextSize = 13
    shopBtn.Font = Enum.Font.GothamBold
    shopBtn.BackgroundColor3 = Color3.fromRGB(30, 45, 80)
    shopBtn.BorderSizePixel = 0
    shopBtn.ZIndex = 3
    shopBtn.Parent = main
    corner(shopBtn, 16)
    stroke(shopBtn, GOLD, 1.2)
    shopBtn.Activated:Connect(function()
        InventoryUI.close()
        SignalBus:Fire(Enums.Signal.OpenShopUI)
    end)

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 36, 0, 36)
    closeBtn.Position = UDim2.new(1, -46, 0, 12)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = GOLD
    closeBtn.TextSize = 20
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(30, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.ZIndex = 3
    closeBtn.Parent = main
    corner(closeBtn, 18)
    closeBtn.Activated:Connect(function() InventoryUI.close() end)

    -- Category Tab Bar (All Categories)
    local tabs = frame(main, "TabBar", UDim2.new(1, -32, 0, 38), UDim2.new(0, 16, 0, 56), NAVY, 0.3)
    corner(tabs, 8)

    local categories = { "All", "CricketBat", "BallSkin", "Celebration", "Emote", "Title", "Nameplate", "LobbyEffect" }
    local catNames   = { "All", "Bats 🏏", "Balls 🔴", "FX 🎆", "Emotes 🤸", "Titles 👑", "Borders 🖼️", "Auras ✨" }
    local tabW = 1 / #categories

    for i, cat in ipairs(categories) do
        local btn = Instance.new("TextButton")
        btn.Name = "Tab_" .. cat
        btn.Size = UDim2.new(tabW, -4, 1, -4)
        btn.Position = UDim2.new((i - 1) * tabW, 2, 0, 2)
        btn.Text = catNames[i]
        btn.TextColor3 = (_selectedCategory == cat) and GOLD or WHITE
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 10
        btn.BackgroundColor3 = (_selectedCategory == cat) and Color3.fromRGB(40, 50, 90) or Color3.fromRGB(20, 26, 50)
        btn.BorderSizePixel = 0
        btn.Parent = tabs
        corner(btn, 6)

        btn.Activated:Connect(function()
            _selectedCategory = cat
            for _, child in ipairs(tabs:GetChildren()) do
                if child:IsA("TextButton") then
                    local isThis = (child.Name == "Tab_" .. cat)
                    child.TextColor3 = isThis and GOLD or WHITE
                    child.BackgroundColor3 = isThis and Color3.fromRGB(40, 50, 90) or Color3.fromRGB(20, 26, 50)
                end
            end
            InventoryUI.refreshGrid()
        end)
    end

    -- Item Scrolling Grid
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "ItemGrid"
    scroll.Size = UDim2.new(1, -32, 0, 440)
    scroll.Position = UDim2.new(0, 16, 0, 104)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 6
    scroll.ScrollBarImageColor3 = GOLD
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.Parent = main
    _gridFrame = scroll
end

-- ─── Refresh Grid ─────────────────────────────────────────────────────────────
function InventoryUI.refreshGrid()
    if not _gridFrame then return end
    _gridFrame:ClearAllChildren()

    local layout = Instance.new("UIGridLayout")
    layout.CellSize = UDim2.new(0, 236, 0, 200)
    layout.CellPadding = UDim2.new(0, 14, 0, 14)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = _gridFrame

    local rarityConfig = (GameConfig.PROGRESSION and GameConfig.PROGRESSION.RARITY_CONFIG) or {}
    local rawOwned     = _inventoryData.Owned or {}
    local equippedMap  = _inventoryData.Equipped or {}
    local itemDetails  = _inventoryData.ItemDetails or {}

    -- Build map of item details for lookup
    local detailLookup = {}
    for _, item in ipairs(itemDetails) do
        local id = item.Id or item.ItemId
        if id then detailLookup[id] = item end
    end

    -- Normalize owned collection (supports both dictionary map and string array)
    local normalizedOwned = {}
    if typeof(rawOwned) == "table" then
        for k, v in pairs(rawOwned) do
            if typeof(k) == "string" and (v == true or v == 1) then
                normalizedOwned[k] = true
            elseif typeof(v) == "string" then
                normalizedOwned[v] = true
            end
        end
    end

    local count = 0
    for itemId in pairs(normalizedOwned) do
        local item = nil
        if GameConfig.getCosmetic then
            item = GameConfig.getCosmetic(itemId)
        end
        if not item and GameConfig.COSMETIC_CATALOG then
            item = GameConfig.COSMETIC_CATALOG[itemId]
        end
        if not item then
            item = detailLookup[itemId]
        end
        if not item then
            item = { Id = itemId, ItemId = itemId, Name = itemId, Category = "CricketBat", Rarity = "Common", Icon = "📦" }
        end

        local cat = item.Category or "CricketBat"
        if _selectedCategory == "All" or cat == _selectedCategory then
            count += 1
            local finalId = item.Id or item.ItemId or itemId
            local rInfo = rarityConfig[item.Rarity] or { Color = GOLD }
            local isEquipped = (equippedMap[cat] == finalId)

            local card = frame(_gridFrame, "Owned_" .. finalId, UDim2.new(0, 236, 0, 200), UDim2.new(), Color3.fromRGB(22, 30, 60), 0)
            card.ZIndex = 3
            corner(card, 12)
            stroke(card, isEquipped and GOLD or rInfo.Color, isEquipped and 2.5 or 1.5)

            -- Icon / Rarity Header
            label(card, "Icon", item.Icon or "📦", UDim2.new(1, 0, 0, 46), UDim2.new(0, 0, 0, 8), WHITE, 34)
            label(card, "Name", item.Name or finalId, UDim2.new(1, -12, 0, 22), UDim2.new(0, 6, 0, 56), WHITE, 14)
            label(card, "Rarity", (item.Rarity or "Common") .. " · " .. cat,
                UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, 80), rInfo.Color, 11)

            -- Action Buttons: Preview & Equip
            local prevBtn = Instance.new("TextButton")
            prevBtn.Name = "PrevBtn"
            prevBtn.Size = UDim2.new(0, 50, 0, 34)
            prevBtn.Position = UDim2.new(0, 10, 1, -44)
            prevBtn.Text = "👁️"
            prevBtn.TextColor3 = WHITE
            prevBtn.TextSize = 15
            prevBtn.Font = Enum.Font.GothamBold
            prevBtn.BackgroundColor3 = Color3.fromRGB(40, 50, 80)
            prevBtn.BorderSizePixel = 0
            prevBtn.ZIndex = 4
            prevBtn.Active = true
            prevBtn.Parent = card
            corner(prevBtn, 8)

            prevBtn.Activated:Connect(function()
                SignalBus:Fire("PreviewCosmetic", item)
            end)

            -- Equip / Unequip Button
            local equipBtn = Instance.new("TextButton")
            equipBtn.Name = "EquipBtn"
            equipBtn.Size = UDim2.new(1, -76, 0, 34)
            equipBtn.Position = UDim2.new(0, 66, 1, -44)
            equipBtn.Font = Enum.Font.GothamBold
            equipBtn.TextSize = 13
            equipBtn.BorderSizePixel = 0
            equipBtn.ZIndex = 4
            equipBtn.Active = true
            equipBtn.Parent = card
            corner(equipBtn, 8)

            if isEquipped then
                equipBtn.Text = "EQUIPPED ✓"
                equipBtn.TextColor3 = DARK
                equipBtn.BackgroundColor3 = GOLD

                equipBtn.Activated:Connect(function()
                    _inventoryData.Equipped[cat] = nil
                    InventoryUI.refreshGrid()
                    local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                    Net.fireServer(Enums.RemoteEvent.UnequipItem, { Category = cat })
                    task.delay(0.4, InventoryUI.fetchAndRefresh)
                end)
            else
                equipBtn.Text = "EQUIP"
                equipBtn.TextColor3 = WHITE
                equipBtn.BackgroundColor3 = GREEN

                equipBtn.Activated:Connect(function()
                    _inventoryData.Equipped[cat] = finalId
                    InventoryUI.refreshGrid()
                    local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                    Net.fireServer(Enums.RemoteEvent.EquipItem, { ItemId = finalId })
                    task.delay(0.4, InventoryUI.fetchAndRefresh)
                end)
            end
        end
    end

    local rows = math.ceil(math.max(1, count) / 3)
    _gridFrame.CanvasSize = UDim2.new(0, 0, 0, rows * 218 + 20)
end

function InventoryUI.fetchAndRefresh(profileFallback)
    if profileFallback and profileFallback.OwnedCosmetics then
        _inventoryData.Owned = profileFallback.OwnedCosmetics
        _inventoryData.Equipped = profileFallback.EquippedCosmetics or {}
        InventoryUI.refreshGrid()
    end

    local Net = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local ok, inv = Net.invokeServer(Enums.RemoteFunction.GetInventoryData)
    if ok and inv and type(inv) == "table" then
        if inv.Owned then
            _inventoryData = inv
        elseif #inv > 0 or next(inv) ~= nil then
            _inventoryData.Owned = inv
        end
        InventoryUI.refreshGrid()
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function InventoryUI.init()
    if _initialized then return end
    _initialized = true
    buildScreen()

    SignalBus:Connect(Enums.Signal.OpenInventoryUI, function()
        InventoryUI.open()
    end)
    SignalBus:Connect("OpenInventoryUI", function()
        InventoryUI.open()
    end)
    SignalBus:Connect("ProfileUpdated", function(profile)
        if profile and profile.OwnedCosmetics then
            _inventoryData.Owned = profile.OwnedCosmetics
            _inventoryData.Equipped = profile.EquippedCosmetics or {}
            InventoryUI.refreshGrid()
        else
            InventoryUI.fetchAndRefresh()
        end
    end)
    SignalBus:Connect("InventoryUpdated", function(inv)
        if inv and type(inv) == "table" and inv.Owned then
            _inventoryData = inv
            InventoryUI.refreshGrid()
        else
            InventoryUI.fetchAndRefresh()
        end
    end)
    SignalBus:Connect(Enums.Signal.ProfileDataUpdated, function(profile)
        if profile and profile.OwnedCosmetics then
            _inventoryData.Owned = profile.OwnedCosmetics
            _inventoryData.Equipped = profile.EquippedCosmetics or {}
            InventoryUI.refreshGrid()
        end
    end)

    print("[InventoryUI] Initialized with real-time inventory synchronization.")
end

function InventoryUI.open()
    buildScreen()
    if not _screenGui or not _mainFrame then return end
    _screenGui.Enabled = true

    local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
    if backdrop then
        backdrop.BackgroundTransparency = 1
        TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 0.55 }, 0.25)
    end

    _mainFrame.Size = UDim2.new(0, 720, 0, 520)
    _mainFrame.Position = UDim2.new(0.5, -360, 0.5, -260)
    _mainFrame.BackgroundTransparency = 0.05
    TweenUtil.play(_mainFrame, "Spring", {
        Size = UDim2.new(0, 780, 0, 560),
        Position = UDim2.new(0.5, -390, 0.5, -280),
    }, 0.35)

    InventoryUI.fetchAndRefresh()
end

function InventoryUI.close()
    if _screenGui and _mainFrame then
        local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
        if backdrop then
            TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 1 }, 0.2)
        end
        TweenUtil.play(_mainFrame, "Smooth", {
            Size = UDim2.new(0, 720, 0, 520),
            Position = UDim2.new(0.5, -360, 0.5, -260),
            BackgroundTransparency = 0.8,
        }, 0.2)
        task.delay(0.2, function()
            if _screenGui then _screenGui.Enabled = false end
        end)
    end
end

return InventoryUI
