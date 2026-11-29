local target = game.StarterPlayer.StarterPlayerScripts.UI.ShopUI
if not target then
    local parent = game.StarterPlayer.StarterPlayerScripts.UI
    target = Instance.new("ModuleScript")
    target.Name = "ShopUI"
    target.Parent = parent
end
target.Source = [====[
--[[
    ShopUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Coin-based cosmetic shop browser with full categories,
             item preview modal, and purchase confirmation dialog.

    RESPONSIBILITIES:
      • Categorized browsing (Bats, Balls, FX, Emotes, Titles, Frames, Auras)
      • Item cards with Rarity badges, Price, and Description
      • Interactive item detail & preview modal
      • Secure client-to-server purchase requests with confirmation prompt
      • Quick equip/unequip for owned items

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
local _initialized = false
local _screenGui: ScreenGui? = nil
local _mainFrame: Frame?     = nil
local _gridFrame: ScrollingFrame? = nil
local _selectedCategory = "All"
local _catalogData = {}

-- ─── UI Factory Helpers ───────────────────────────────────────────────────────
local GOLD  = Color3.fromRGB(255, 215, 0)
local DARK  = Color3.fromRGB(10, 14, 30)
local NAVY  = Color3.fromRGB(16, 24, 52)
local WHITE = Color3.fromRGB(240, 240, 240)
local GREY  = Color3.fromRGB(160, 165, 185)
local GREEN = Color3.fromRGB(40, 180, 80)
local RED   = Color3.fromRGB(220, 60, 60)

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

-- ─── Toast Notification ───────────────────────────────────────────────────────
local function showToast(message: string, isSuccess: boolean)
    if not _screenGui then return end
    local toast = frame(_screenGui, "ShopToast", UDim2.new(0, 360, 0, 48), UDim2.new(0.5, -180, 0, 20),
        isSuccess and GREEN or RED, 0)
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

-- ─── Confirmation Modal ───────────────────────────────────────────────────────
local function showPurchaseConfirmation(item: table, onConfirm: () -> ())
    if not _screenGui then return end

    local modal = frame(_screenGui, "ConfirmModal", UDim2.new(0, 400, 0, 240), UDim2.new(0.5, -200, 0.5, -120), DARK, 0)
    corner(modal, 16)
    stroke(modal, GOLD, 2.5)

    label(modal, "Title", "CONFIRM PURCHASE", UDim2.new(1, 0, 0, 36), UDim2.new(0, 0, 0, 14), GOLD, 18)
    label(modal, "ItemName", item.Icon .. "  " .. item.Name, UDim2.new(1, -20, 0, 28), UDim2.new(0, 10, 0, 56), WHITE, 16)
    label(modal, "Question", ("Purchase this item for %d Coins?"):format(item.Price), UDim2.new(1, -20, 0, 24), UDim2.new(0, 10, 0, 92), GREY, 13)

    -- Confirm Button
    local buyBtn = Instance.new("TextButton")
    buyBtn.Name = "ConfirmBuyBtn"
    buyBtn.Size = UDim2.new(0, 150, 0, 42)
    buyBtn.Position = UDim2.new(0.5, -160, 1, -60)
    buyBtn.Text = "BUY 🪙"
    buyBtn.TextColor3 = DARK
    buyBtn.TextSize = 15
    buyBtn.Font = Enum.Font.GothamBold
    buyBtn.BackgroundColor3 = GOLD
    buyBtn.BorderSizePixel = 0
    buyBtn.Parent = modal
    corner(buyBtn, 10)

    buyBtn.Activated:Connect(function()
        modal:Destroy()
        onConfirm()
    end)

    -- Cancel Button
    local cancelBtn = Instance.new("TextButton")
    cancelBtn.Name = "CancelBuyBtn"
    cancelBtn.Size = UDim2.new(0, 150, 0, 42)
    cancelBtn.Position = UDim2.new(0.5, 10, 1, -60)
    cancelBtn.Text = "CANCEL"
    cancelBtn.TextColor3 = WHITE
    cancelBtn.TextSize = 15
    cancelBtn.Font = Enum.Font.GothamBold
    cancelBtn.BackgroundColor3 = Color3.fromRGB(50, 55, 80)
    cancelBtn.BorderSizePixel = 0
    cancelBtn.Parent = modal
    corner(cancelBtn, 10)

    cancelBtn.Activated:Connect(function()
        modal:Destroy()
    end)

    -- Pop in
    modal.Size = UDim2.new(0, 80, 0, 50)
    modal.Position = UDim2.new(0.5, -40, 0.5, -25)
    TweenService:Create(modal, TweenInfo.new(0.25, Enum.EasingStyle.Back), {
        Size = UDim2.new(0, 400, 0, 240),
        Position = UDim2.new(0.5, -200, 0.5, -120),
    }):Play()
end

-- ─── Item Detail & Preview Modal ──────────────────────────────────────────────
local function showItemDetailModal(item: table)
    if not _screenGui then return end

    local rarityConfig = (GameConfig.PROGRESSION and GameConfig.PROGRESSION.RARITY_CONFIG) or {}
    local rInfo = rarityConfig[item.Rarity] or { Color = GOLD }

    local detail = frame(_screenGui, "ItemDetailModal", UDim2.new(0, 460, 0, 360), UDim2.new(0.5, -230, 0.5, -180), DARK, 0)
    corner(detail, 18)
    stroke(detail, rInfo.Color, 2)

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 34, 0, 34)
    closeBtn.Position = UDim2.new(1, -42, 0, 10)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = GOLD
    closeBtn.TextSize = 18
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = detail
    corner(closeBtn, 10)
    closeBtn.Activated:Connect(function() detail:Destroy() end)

    -- Icon & Header
    label(detail, "Icon", item.Icon or "📦", UDim2.new(1, 0, 0, 55), UDim2.new(0, 0, 0, 20), WHITE, 48)
    label(detail, "Name", item.Name, UDim2.new(1, -40, 0, 26), UDim2.new(0, 20, 0, 80), WHITE, 18)
    label(detail, "Rarity", (item.Rarity or "Common") .. " · " .. (item.Category or "Cosmetic"),
        UDim2.new(1, -40, 0, 20), UDim2.new(0, 20, 0, 108), rInfo.Color, 13)

    -- Description Box
    local descBox = frame(detail, "DescBox", UDim2.new(1, -40, 0, 70), UDim2.new(0, 20, 0, 138), NAVY, 0.4)
    corner(descBox, 10)
    local descLbl = label(descBox, "Desc", item.Description or "Exclusive cricket cosmetic.",
        UDim2.new(1, -16, 1, -16), UDim2.new(0, 8, 0, 8), GREY, 12, Enum.TextXAlignment.Center)
    descLbl.TextWrapped = true

    -- Action Buttons (Preview, Buy, or Equip)
    local actionY = 225

    -- Preview Button
    local prevBtn = Instance.new("TextButton")
    prevBtn.Name = "PreviewBtn"
    prevBtn.Size = UDim2.new(0, 190, 0, 44)
    prevBtn.Position = UDim2.new(0, 20, 0, actionY)
    prevBtn.Text = "PREVIEW 👁️"
    prevBtn.TextColor3 = WHITE
    prevBtn.TextSize = 14
    prevBtn.Font = Enum.Font.GothamBold
    prevBtn.BackgroundColor3 = Color3.fromRGB(40, 60, 110)
    prevBtn.BorderSizePixel = 0
    prevBtn.Parent = detail
    corner(prevBtn, 10)

    prevBtn.Activated:Connect(function()
        showToast("Previewing " .. item.Name .. " (" .. item.Category .. ")", true)
        SignalBus:Fire("PreviewCosmetic", item)
    end)

    -- Right Action Button (Buy / Equip / Equipped)
    local mainActionBtn = Instance.new("TextButton")
    mainActionBtn.Size = UDim2.new(0, 210, 0, 44)
    mainActionBtn.Position = UDim2.new(1, -230, 0, actionY)
    mainActionBtn.Font = Enum.Font.GothamBold
    mainActionBtn.TextSize = 14
    mainActionBtn.BorderSizePixel = 0
    mainActionBtn.Parent = detail
    corner(mainActionBtn, 10)

    if item.Owned then
        if item.Equipped then
            mainActionBtn.Text = "EQUIPPED ✓"
            mainActionBtn.TextColor3 = DARK
            mainActionBtn.BackgroundColor3 = GOLD

            mainActionBtn.Activated:Connect(function()
                local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                Net.fireServer(Enums.RemoteEvent.UnequipItem, { Category = item.Category })
                detail:Destroy()
                task.delay(0.4, ShopUI.fetchAndRefresh)
            end)
        else
            mainActionBtn.Text = "EQUIP"
            mainActionBtn.TextColor3 = WHITE
            mainActionBtn.BackgroundColor3 = GREEN

            mainActionBtn.Activated:Connect(function()
                local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                Net.fireServer(Enums.RemoteEvent.EquipItem, { ItemId = item.Id })
                detail:Destroy()
                task.delay(0.4, ShopUI.fetchAndRefresh)
            end)
        end
    else
        mainActionBtn.Text = "BUY: 🪙 " .. tostring(item.Price)
        mainActionBtn.TextColor3 = DARK
        mainActionBtn.BackgroundColor3 = item.CanAfford and GOLD or Color3.fromRGB(120, 100, 40)

        mainActionBtn.Activated:Connect(function()
            if item.CanAfford then
                showPurchaseConfirmation(item, function()
                    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                    Net.fireServer(Enums.RemoteEvent.PurchaseItem, { ItemId = item.Id })
                    detail:Destroy()
                    task.delay(0.5, ShopUI.fetchAndRefresh)
                end)
            else
                TweenUtil.shake(mainActionBtn, 6)
                showToast("Not enough Coins for this item!", false)
            end
        end)
    end

    -- Pop in
    detail.Size = UDim2.new(0, 100, 0, 80)
    detail.Position = UDim2.new(0.5, -50, 0.5, -40)
    TweenService:Create(detail, TweenInfo.new(0.28, Enum.EasingStyle.Back), {
        Size = UDim2.new(0, 460, 0, 360),
        Position = UDim2.new(0.5, -230, 0.5, -180),
    }):Play()
end

-- ─── Build Screen ─────────────────────────────────────────────────────────────
local function buildScreen()
    if _screenGui then return end

    _screenGui = Instance.new("ScreenGui")
    _screenGui.Name = "ShopGui"
    _screenGui.ResetOnSpawn = false
    _screenGui.DisplayOrder = 20
    _screenGui.Enabled = false
    _screenGui.Parent = PlayerGui

    -- Backdrop
    local backdrop = frame(_screenGui, "Backdrop", UDim2.new(1, 0, 1, 0), UDim2.new(), Color3.new(0,0,0), 0.55)
    backdrop.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            ShopUI.close()
        end
    end)

    -- Main Container
    local main = frame(_screenGui, "MainFrame", UDim2.new(0, 760, 0, 540), UDim2.new(0.5, -380, 0.5, -270), DARK, 0.05)
    corner(main, 18)
    stroke(main, GOLD, 2)
    _mainFrame = main

    -- Header
    label(main, "Title", "🛒  COSMETIC COIN SHOP", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 10), GOLD, 22)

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
    closeBtn.Activated:Connect(function() ShopUI.close() end)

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
            ShopUI.refreshGrid()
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
function ShopUI.refreshGrid()
    if not _gridFrame then return end
    _gridFrame:ClearAllChildren()

    local layout = Instance.new("UIGridLayout")
    layout.CellSize = UDim2.new(0, 226, 0, 192)
    layout.CellPadding = UDim2.new(0, 12, 0, 12)
    layout.Parent = _gridFrame

    local rarityConfig = (GameConfig.PROGRESSION and GameConfig.PROGRESSION.RARITY_CONFIG) or {}

    local count = 0
    for _, item in ipairs(_catalogData) do
        if _selectedCategory == "All" or item.Category == _selectedCategory then
            count += 1
            local rInfo = rarityConfig[item.Rarity] or { Color = GOLD }

            local card = frame(_gridFrame, "ItemCard_" .. item.Id, UDim2.new(), UDim2.new(), NAVY, 0.2)
            corner(card, 12)
            stroke(card, rInfo.Color, 1.5)

            -- Clickable card area opens Item Detail Modal
            local cardBtn = Instance.new("TextButton")
            cardBtn.Size = UDim2.new(1, 0, 1, -44)
            cardBtn.BackgroundTransparency = 1
            cardBtn.Text = ""
            cardBtn.Parent = card
            cardBtn.Activated:Connect(function()
                showItemDetailModal(item)
            end)

            -- Icon / Rarity Header
            label(card, "Icon", item.Icon or "📦", UDim2.new(1, 0, 0, 42), UDim2.new(0, 0, 0, 8), WHITE, 32)
            label(card, "Name", item.Name, UDim2.new(1, -12, 0, 20), UDim2.new(0, 6, 0, 52), WHITE, 14)
            label(card, "Rarity", item.Rarity .. " · " .. item.Category, UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, 74), rInfo.Color, 11)
            local descLbl = label(card, "Desc", item.Description or "", UDim2.new(1, -16, 0, 32), UDim2.new(0, 8, 0, 94), GREY, 10)
            descLbl.TextWrapped = true

            -- Action Button (Buy / Owned)
            local buyBtn = Instance.new("TextButton")
            buyBtn.Name = "BuyBtn"
            buyBtn.Size = UDim2.new(1, -20, 0, 32)
            buyBtn.Position = UDim2.new(0, 10, 1, -38)
            buyBtn.Font = Enum.Font.GothamBold
            buyBtn.TextSize = 13
            buyBtn.BorderSizePixel = 0
            buyBtn.Parent = card
            corner(buyBtn, 8)

            if item.Owned then
                buyBtn.Text = item.Equipped and "EQUIPPED ✓" or "OWNED (EQUIP)"
                buyBtn.TextColor3 = item.Equipped and DARK or WHITE
                buyBtn.BackgroundColor3 = item.Equipped and GOLD or Color3.fromRGB(40, 50, 70)

                buyBtn.Activated:Connect(function()
                    showItemDetailModal(item)
                end)
            else
                buyBtn.Text = "🪙 " .. tostring(item.Price)
                buyBtn.TextColor3 = DARK
                buyBtn.BackgroundColor3 = item.CanAfford and GOLD or Color3.fromRGB(120, 100, 40)

                buyBtn.Activated:Connect(function()
                    if item.CanAfford then
                        showPurchaseConfirmation(item, function()
                            local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
                            Net.fireServer(Enums.RemoteEvent.PurchaseItem, { ItemId = item.Id })
                            task.delay(0.5, ShopUI.fetchAndRefresh)
                        end)
                    else
                        TweenUtil.shake(buyBtn, 6)
                        showToast("Not enough Coins!", false)
                    end
                end)
            end
        end
    end

    local rows = math.ceil(count / 3)
    _gridFrame.CanvasSize = UDim2.new(0, 0, 0, rows * 204 + 20)
end

function ShopUI.fetchAndRefresh()
    local Net = require(LocalPlayer.PlayerGui.Parent:WaitForChild("StarterPlayerScripts"):WaitForChild("Systems"):WaitForChild("NetworkManager"))
    local ok, catalog = pcall(function()
        return Net.invokeServer(Enums.RemoteFunction.GetShopCatalog)
    end)
    if ok and catalog then
        _catalogData = catalog
        ShopUI.refreshGrid()
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function ShopUI.init()
    if _initialized then return end
    _initialized = true
    buildScreen()

    SignalBus:Connect(Enums.Signal.OpenShopUI, function()
        ShopUI.open()
    end)

    print("[ShopUI] Initialized.")
end

function ShopUI.open()
    buildScreen()
    if not _screenGui or not _mainFrame then return end
    ShopUI.fetchAndRefresh()
    _screenGui.Enabled = true
    TweenUtil.play(_mainFrame, "Spring", { Position = UDim2.new(0.5, -380, 0.5, -270) })
end

function ShopUI.close()
    if _screenGui then _screenGui.Enabled = false end
end

return ShopUI

]====]
return "Synced ShopUI"
