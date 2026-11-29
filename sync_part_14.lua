local target = game.StarterPlayer.StarterPlayerScripts.UI.InventoryUI
if not target then
    local parent = game.StarterPlayer.StarterPlayerScripts.UI
    target = Instance.new("ModuleScript")
    target.Name = "InventoryUI"
    target.Parent = parent
end
target.Source = [====[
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
local _inventoryData = { Owned = {}, Equipped = {}, Favorites = {}, ItemDetails = {} }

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
    _screenGui.DisplayOrder = 20
    _screenGui.Enabled = false
    _screenGui.Parent = PlayerGui

    -- Backdrop
    local backdrop = frame(_screenGui, "Backdrop", UDim2.new(1, 0, 1, 0), UDim2.new(), Color3.new(0,0,0), 0.55)
    backdrop.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            InventoryUI.close()
        end
    end)

    -- Main Container
    local main = frame(_screenGui, "MainFrame", UDim2.new(0, 760, 0, 540), UDim2.new(0.5, -380, 0.5, -270), DARK, 0.05)
    corner(main, 18)
    stroke(main, GOLD, 2)
    _mainFrame = main

    -- Header
    label(main, "Title", "🎒  COSMETIC INVENTORY", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 10), GOLD, 22)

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
    closeBtn.Parent = main
    corner(closeBtn, 18)
    closeBtn.Activated:Connect(function() InventoryUI.close() end)

    -- Category Tab Bar (All 8 Categories)
    local tabs = frame(main, "TabBar", UDim2.new(1, -32, 0, 38), UDim2.new(0, 16, 0, 56), NAVY, 0.3)
    corner(tabs, 8)

    local categories = { "All", "CricketBat", "BallSkin", "Celebration", "Emote", "Title", "Nameplate", "LobbyEffect" }
    local catNames   = { "All", "Bats 🏏", "Balls 🔴", "FX 🎆", "Emotes 🤸", "Titles 👑", "Frames 🖼️", "Auras ✨" }
    local tabW = 1 / #categories

    for i, cat in ipairs(categories) do
        local btn = Instance.new("TextButton")
        btn.Name = "Tab_" .. cat
        btn.Size = UDim2.new(tabW, -4, 1, -4)
        btn.Position = UDim2.new((i - 1) * tabW, 2, 0, 2)
        btn.Text = catNames[i]
        btn.TextColor3 = (_selectedCategory == cat) and GOLD or WHITE
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.BackgroundColor3 = (_selectedCategory == cat) and Color3.fromRGB(40, 50, 90) or Color3.fromRGB(20, 26, 50)
        btn.BorderSizePixel = 0
        btn.Parent = tabs
        corner(btn, 6)

        btn.Activated:Connect(function()
            _selectedCategory = cat
            InventoryUI.refreshGrid()
        end)
    end

    -- Item Scrolling Grid
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "ItemGrid"
    scroll.Size = UDim2.new(1, -32, 0, 410)
    scroll.Position = UDim2.new(0, 16, 0, 104)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 6
    scroll.ScrollBarImageColor3 = GOLD
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.Parent = main
    _gridFrame = scroll

    local layout = Instance.new("UIGridLayout")
    layout.CellSize = UDim2.new(0, 226, 0, 192)
    layout.CellPadding = UDim2.new(0, 12, 0, 12)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll
end

-- ─── Refresh Grid ─────────────────────────────────────────────────────────────
function InventoryUI.refreshGrid()
    if not _gridFrame then return end
    _gridFrame:ClearAllChildren()

    local layout = Instance.new("UIGridLayout")
    layout.CellSize = UDim2.new(0, 226, 0, 192)
    layout.CellPadding = UDim2.new(0, 12, 0, 12)
    layout.Parent = _gridFrame

    local rarityConfig = (GameConfig.PROGRESSION and GameConfig.PROGRESSION.RARITY_CONFIG) or {}
    local ownedMap     = _inventoryData.Owned or {}
    local equippedMap  = _inventoryData.Equipped or {}
    local itemDetails  = _inventoryData.ItemDetails or {}

    -- Build map of item details for lookup
    local detailLookup = {}
    for _, item in ipairs(itemDetails) do
        detailLookup[item.Id] = item
    end

    -- Also check shop items as fallback
    for _, item in ipairs((GameConfig.PROGRESSION and GameConfig.PROGRESSION.SHOP_ITEMS) or {}) do
        if not detailLookup[item.Id] then
            detailLookup[item.Id] = item
        end
    end

    local count = 0
    for itemId in pairs(ownedMap) do
        local item = detailLookup[itemId] or { Id = itemId, Name = itemId, Category = "CricketBat", Rarity = "Common", Icon = "📦" }

        if _selectedCategory == "All" or item.Category == _selectedCategory then
            count += 1
            local rInfo = rarityConfig[item.Rarity] or { Color = GOLD }
            local isEquipped = (equippedMap[item.Category] == item.Id)

            local card = frame(_gridFrame, "Owned_" .. item.Id, UDim2.new(), UDim2.new(), NAVY, 0.2)
            corner(card, 12)
            stroke(card, isEquipped and GOLD or rInfo.Color, isEquipped and 2.5 or 1.5)

            -- Icon / Rarity Header
            label(card, "Icon", item.Icon or "📦", UDim2.new(1, 0, 0, 42), UDim2.new(0, 0, 0, 8), WHITE, 32)
            label(card, "Name", item.Name, UDim2.new(1, -12, 0, 20), UDim2.new(0, 6, 0, 52), WHITE, 14)
            label(card, "Rarity", (item.Rarity or "Common") .. " · " .. (item.Category or "Cosmetic"),
                UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, 74), rInfo.Color, 11)

            -- Action Buttons: Preview & Equip
            local prevBtn = Instance.new("TextButton")
            prevBtn.Name = "PrevBtn"
            prevBtn.Size = UDim2.new(0, 44, 0, 32)
            prevBtn.Position = UDim2.new(0, 10, 1, -38)
            prevBtn.Text = "👁️"
            prevBtn.TextColor3 = WHITE
            prevBtn.TextSize = 14
            prevBtn.Font = Enum.Font.GothamBold
            prevBtn.BackgroundColor3 = Color3.fromRGB(40, 50, 80)
            prevBtn.BorderSizePixel = 0
            prevBtn.Parent = card
            corner(prevBtn, 8)

            prevBtn.Activated:Connect(function()
                SignalBus:Fire("PreviewCosmetic", item)
            end)

            -- Equip / Unequip Button
            local equipBtn = Instance.new("TextButton")
            equipBtn.Name = "EquipBtn"
            equipBtn.Size = UDim2.new(1, -68, 0, 32)
            equipBtn.Position = UDim2.new(0, 58, 1, -38)
            equipBtn.Font = Enum.Font.GothamBold
            equipBtn.TextSize = 13
            equipBtn.BorderSizePixel = 0
            equipBtn.Parent = card
            corner(equipBtn, 8)

            if isEquipped then
                equipBtn.Text = "EQUIPPED ✓"
                equipBtn.TextColor3 = DARK
                equipBtn.BackgroundColor3 = GOLD

                equipBtn.Activated:Connect(function()
                    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                    Net.fireServer(Enums.RemoteEvent.UnequipItem, { Category = item.Category })
                    task.delay(0.4, InventoryUI.fetchAndRefresh)
                end)
            else
                equipBtn.Text = "EQUIP"
                equipBtn.TextColor3 = WHITE
                equipBtn.BackgroundColor3 = GREEN

                equipBtn.Activated:Connect(function()
                    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                    Net.fireServer(Enums.RemoteEvent.EquipItem, { ItemId = item.Id })
                    task.delay(0.4, InventoryUI.fetchAndRefresh)
                end)
            end
        end
    end

    local rows = math.ceil(math.max(1, count) / 3)
    _gridFrame.CanvasSize = UDim2.new(0, 0, 0, rows * 204 + 20)
end

function InventoryUI.fetchAndRefresh()
    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local ok, inv = pcall(function()
        return Net.invokeServer(Enums.RemoteFunction.GetInventoryData)
    end)
    if ok and inv then
        _inventoryData = inv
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

    print("[InventoryUI] Initialized.")
end

function InventoryUI.open()
    buildScreen()
    if not _screenGui or not _mainFrame then return end
    InventoryUI.fetchAndRefresh()
    _screenGui.Enabled = true
    TweenUtil.play(_mainFrame, "Spring", { Position = UDim2.new(0.5, -380, 0.5, -270) })
end

function InventoryUI.close()
    if _screenGui then _screenGui.Enabled = false end
end

return InventoryUI

]====]
return "Synced InventoryUI"
