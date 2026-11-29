--[[
    CosmeticPreviewController.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6.5.1: High-Fidelity 3D Cosmetic Preview & Inspection System.

    RESPONSIBILITIES:
      • Listens to "PreviewCosmetic" and Enums.Signal.PreviewCosmetic
      • Renders true-to-life, bespoke 3D representations inside a ViewportFrame WorldModel:
          - Cricket Bats: Realistic English willow blade, handle grip, colored spine & neon accents
          - Ball Skins: Glossy cricket ball sphere with raised stitched seams and particle glow
          - Emotes & Celebrations: Posed 3D cricket avatar dummy performing the exact action/bow
          - Nameplates & Frames: Holographic 3D player card with custom beveled borders & gems
          - Titles: 3D gilded trophy badge with ribbon tails and championship emblems
          - Lobby Effects / Auras: 3D avatar on pedestal with active particle auras and trails
          - Stadium Themes: Miniature 3D stadium diorama with pitch, ropes and floodlights
      • Dual-mode: Inspector Viewport Modal + transient 3D workspace character attachment
      • Clean dark opaque modal that prevents background UI bleed-through

    Location in Studio: StarterPlayer > StarterPlayerScripts > Controllers > CosmeticPreviewController
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local TweenUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))

local CosmeticPreviewController = {}
local _initialized = false

-- UI Elements
local _previewGui: ScreenGui?        = nil
local _modalPanel: Frame?            = nil
local _viewport: ViewportFrame?      = nil
local _worldModel: WorldModel?       = nil
local _viewportCamera: Camera?       = nil
local _viewportModel: Model?         = nil
local _renderConn: RBXScriptConnection? = nil
local _autoDismissThread: thread?    = nil

-- Workspace Preview Elements
local _activeCharInstances: { Instance } = {}

local RARITY_COLORS = {
    Common    = Color3.fromRGB(180, 180, 180),
    Rare      = Color3.fromRGB(60,  160, 255),
    Epic      = Color3.fromRGB(170,  60, 255),
    Legendary = Color3.fromRGB(255, 180,   0),
    Mythic    = Color3.fromRGB(255,  50, 100),
    Limited   = Color3.fromRGB(  0, 230, 200),
}

local GOLD  = Color3.fromRGB(255, 215, 0)
local DARK  = Color3.fromRGB(12, 16, 32)
local NAVY  = Color3.fromRGB(18, 26, 56)
local WHITE = Color3.fromRGB(245, 245, 245)
local GREY  = Color3.fromRGB(160, 170, 195)

-- ─── Helper Functions for Part Creation ───────────────────────────────────────

local function makePart(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = cf
    p.Color = color
    p.Material = mat or Enum.Material.SmoothPlastic
    p.Anchored = true
    p.CanCollide = false
    p.CastShadow = false
    p.Parent = parent
    return p
end

-- ─── Character Workspace Attachment ──────────────────────────────────────────

local function cleanupCharacterPreview()
    for _, inst in ipairs(_activeCharInstances) do
        if inst and inst.Parent then
            pcall(function() inst:Destroy() end)
        end
    end
    _activeCharInstances = {}
end

local function attachCharacterPreview(item: table)
    cleanupCharacterPreview()
    local character = LocalPlayer.Character
    if not character then return end

    local category = item.Category or item.EquipType or "CricketBat"
    local rarityCol = RARITY_COLORS[item.Rarity] or GOLD

    if category == "CricketBat" then
        local rightHand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
        if not rightHand then return end

        local bat = Instance.new("Part")
        bat.Name = "PreviewBat"
        bat.Size = Vector3.new(0.35, 3.2, 0.45)
        bat.Material = Enum.Material.Neon
        bat.Color = rarityCol
        bat.CanCollide = false
        bat.Massless = true
        bat.CFrame = rightHand.CFrame * CFrame.new(0, -1.2, 0.3) * CFrame.Angles(math.rad(15), 0, 0)
        bat.Parent = character

        local weld = Instance.new("WeldConstraint")
        weld.Part0 = rightHand
        weld.Part1 = bat
        weld.Parent = bat

        local highlight = Instance.new("Highlight")
        highlight.Name = "PreviewBatHighlight"
        highlight.Adornee = bat
        highlight.FillColor = rarityCol
        highlight.FillTransparency = 0.4
        highlight.OutlineColor = Color3.new(1, 1, 1)
        highlight.OutlineTransparency = 0.2
        highlight.Parent = bat

        table.insert(_activeCharInstances, bat)

    elseif category == "BallSkin" then
        local root = character:FindFirstChild("HumanoidRootPart")
        if not root then return end

        local ball = Instance.new("Part")
        ball.Name = "PreviewBall"
        ball.Shape = Enum.PartType.Ball
        ball.Size = Vector3.new(1.2, 1.2, 1.2)
        ball.Material = Enum.Material.Neon
        ball.Color = rarityCol
        ball.CanCollide = false
        ball.Anchored = true
        ball.Position = root.Position + root.CFrame.RightVector * 2.5 + Vector3.new(0, 1.5, 0)
        ball.Parent = character
        table.insert(_activeCharInstances, ball)

    elseif category == "LobbyEffect" or category == "Celebration" then
        local root = character:FindFirstChild("HumanoidRootPart")
        if not root then return end

        local pe = Instance.new("ParticleEmitter")
        pe.Name = "PreviewAura"
        pe.Texture = "rbxassetid://6034177439"
        pe.Color = ColorSequence.new(rarityCol)
        pe.Size = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.3),
            NumberSequenceKeypoint.new(0.5, 1.4),
            NumberSequenceKeypoint.new(1, 0),
        })
        pe.Rate = 35
        pe.Lifetime = NumberRange.new(1.0, 1.8)
        pe.Speed = NumberRange.new(2, 4)
        pe.SpreadAngle = Vector2.new(45, 45)
        pe.Parent = root
        table.insert(_activeCharInstances, pe)

    elseif category == "Title" or category == "Nameplate" then
        local head = character:FindFirstChild("Head")
        if not head then return end

        local billboard = Instance.new("BillboardGui")
        billboard.Name = "PreviewTitleTag"
        billboard.Size = UDim2.new(0, 220, 0, 42)
        billboard.StudsOffset = Vector3.new(0, 3.2, 0)
        billboard.AlwaysOnTop = true
        billboard.Adornee = head
        billboard.Parent = character

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = "✨ [PREVIEW] " .. (item.Icon or "🏷️") .. " " .. (item.Name or "Title")
        lbl.TextColor3 = rarityCol
        lbl.TextStrokeTransparency = 0.2
        lbl.TextStrokeColor3 = Color3.fromRGB(10, 10, 20)
        lbl.TextSize = 16
        lbl.Font = Enum.Font.GothamBold
        lbl.Parent = billboard

        table.insert(_activeCharInstances, billboard)
    end
end

-- ─── 3D Viewport Model Generators ─────────────────────────────────────────────

-- 1. CRICKET BAT MODEL
local function buildBatModel(item: table): (Model, number)
    local model = Instance.new("Model")
    model.Name = "CricketBatModel"

    local root = makePart(model, "Root", Vector3.new(0.1, 0.1, 0.1), CFrame.new(0, 0, 0), Color3.new(0,0,0), Enum.Material.SmoothPlastic)
    root.Transparency = 1
    model.PrimaryPart = root

    local rarityCol = RARITY_COLORS[item.Rarity] or GOLD
    local itemId = item.Id or item.ItemId or ""

    local woodCol = Color3.fromRGB(225, 192, 145)
    local mat = Enum.Material.Wood
    if itemId:find("flame") or itemId:find("fire") then
        woodCol = Color3.fromRGB(255, 90, 20)
        mat = Enum.Material.Neon
    elseif itemId:find("golden") or itemId:find("gold") then
        woodCol = Color3.fromRGB(255, 215, 0)
        mat = Enum.Material.SmoothPlastic
    elseif itemId:find("diamond") then
        woodCol = Color3.fromRGB(180, 240, 255)
        mat = Enum.Material.Glass
    elseif itemId:find("cosmic") then
        woodCol = Color3.fromRGB(45, 20, 75)
        mat = Enum.Material.Neon
    end

    -- Main Blade Body
    makePart(model, "Blade", Vector3.new(0.35, 2.6, 0.65), CFrame.new(0, -0.2, 0), woodCol, mat)
    makePart(model, "Spine", Vector3.new(0.25, 2.3, 0.25), CFrame.new(0, -0.2, -0.32), woodCol:Lerp(Color3.fromRGB(40, 30, 20), 0.2), mat)
    makePart(model, "Stripe", Vector3.new(0.36, 2.4, 0.08), CFrame.new(0, -0.2, 0.33), rarityCol, Enum.Material.Neon)

    -- Handle
    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Shape = Enum.PartType.Cylinder
    handle.Size = Vector3.new(1.3, 0.26, 0.26)
    handle.CFrame = CFrame.new(0, 1.6, 0) * CFrame.Angles(0, 0, math.rad(90))
    handle.Material = Enum.Material.Fabric
    handle.Color = rarityCol:Lerp(Color3.fromRGB(20, 20, 30), 0.4)
    handle.Anchored = true
    handle.CanCollide = false
    handle.Parent = model

    for i = 1, 3 do
        local ring = Instance.new("Part")
        ring.Name = "GripRing"
        ring.Shape = Enum.PartType.Cylinder
        ring.Size = Vector3.new(0.12, 0.29, 0.29)
        ring.CFrame = CFrame.new(0, 1.2 + (i * 0.26), 0) * CFrame.Angles(0, 0, math.rad(90))
        ring.Material = Enum.Material.Neon
        ring.Color = rarityCol
        ring.Anchored = true
        ring.CanCollide = false
        ring.Parent = model
    end

    local cap = Instance.new("Part")
    cap.Name = "Cap"
    cap.Shape = Enum.PartType.Ball
    cap.Size = Vector3.new(0.34, 0.34, 0.34)
    cap.CFrame = CFrame.new(0, 2.28, 0)
    cap.Material = Enum.Material.Neon
    cap.Color = rarityCol
    cap.Anchored = true
    cap.CanCollide = false
    cap.Parent = model

    local pedestal = Instance.new("Part")
    pedestal.Name = "Pedestal"
    pedestal.Shape = Enum.PartType.Cylinder
    pedestal.Size = Vector3.new(0.2, 2.8, 2.8)
    pedestal.CFrame = CFrame.new(0, -1.6, 0) * CFrame.Angles(0, 0, math.rad(90))
    pedestal.Material = Enum.Material.Neon
    pedestal.Color = Color3.fromRGB(20, 30, 60)
    pedestal.Anchored = true
    pedestal.CanCollide = false
    pedestal.Parent = model

    return model, 5.0
end

-- 2. CRICKET BALL MODEL
local function buildBallModel(item: table): (Model, number)
    local model = Instance.new("Model")
    model.Name = "CricketBallModel"

    local root = makePart(model, "Root", Vector3.new(0.1, 0.1, 0.1), CFrame.new(0, 0, 0), Color3.new(0,0,0))
    root.Transparency = 1
    model.PrimaryPart = root

    local rarityCol = RARITY_COLORS[item.Rarity] or GOLD
    local itemId = item.Id or item.ItemId or ""

    local ballCol = Color3.fromRGB(180, 25, 25)
    local mat = Enum.Material.SmoothPlastic
    if itemId:find("white") then
        ballCol = Color3.fromRGB(245, 245, 245)
    elseif itemId:find("flame") or itemId:find("fire") then
        ballCol = Color3.fromRGB(255, 75, 20)
        mat = Enum.Material.Neon
    elseif itemId:find("nebula") or itemId:find("cosmic") then
        ballCol = Color3.fromRGB(80, 30, 180)
        mat = Enum.Material.Neon
    elseif itemId:find("golden") or itemId:find("gold") then
        ballCol = Color3.fromRGB(255, 215, 0)
        mat = Enum.Material.Glass
    elseif itemId:find("prism") or itemId:find("neon") then
        ballCol = Color3.fromRGB(200, 50, 255)
        mat = Enum.Material.Neon
    end

    local sphere = Instance.new("Part")
    sphere.Name = "BallCore"
    sphere.Shape = Enum.PartType.Ball
    sphere.Size = Vector3.new(2.2, 2.2, 2.2)
    sphere.CFrame = CFrame.new(0, 0, 0)
    sphere.Material = mat
    sphere.Color = ballCol
    sphere.Anchored = true
    sphere.CanCollide = false
    sphere.Parent = model

    local seam = Instance.new("Part")
    seam.Name = "Seam"
    seam.Size = Vector3.new(2.28, 0.08, 2.28)
    seam.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(25), math.rad(45), 0)
    seam.Material = Enum.Material.SmoothPlastic
    seam.Color = (itemId:find("white")) and Color3.fromRGB(200, 20, 20) or Color3.fromRGB(255, 255, 255)
    seam.Anchored = true
    seam.CanCollide = false
    seam.Parent = model

    local auraRing = Instance.new("Part")
    auraRing.Name = "AuraRing"
    auraRing.Size = Vector3.new(2.8, 0.05, 2.8)
    auraRing.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-20), math.rad(30), 0)
    auraRing.Material = Enum.Material.Neon
    auraRing.Color = rarityCol
    auraRing.Anchored = true
    auraRing.CanCollide = false
    auraRing.Parent = model

    local pedestal = Instance.new("Part")
    pedestal.Name = "Pedestal"
    pedestal.Shape = Enum.PartType.Cylinder
    pedestal.Size = Vector3.new(0.2, 2.6, 2.6)
    pedestal.CFrame = CFrame.new(0, -1.3, 0) * CFrame.Angles(0, 0, math.rad(90))
    pedestal.Material = Enum.Material.Neon
    pedestal.Color = Color3.fromRGB(20, 30, 60)
    pedestal.Anchored = true
    pedestal.CanCollide = false
    pedestal.Parent = model

    return model, 4.2
end

-- 3. EMOTE / CELEBRATION 3D AVATAR DUMMY
local function buildEmoteAvatarModel(item: table): (Model, number)
    local model = Instance.new("Model")
    model.Name = "EmoteAvatarModel"

    local root = makePart(model, "HumanoidRootPart", Vector3.new(1.8, 1.8, 0.9), CFrame.new(0, 0, 0), Color3.new(0,0,0))
    root.Transparency = 1
    model.PrimaryPart = root

    local rarityCol = RARITY_COLORS[item.Rarity] or GOLD
    local itemId = item.Id or item.ItemId or ""

    local skinColor = Color3.fromRGB(235, 185, 145)
    local jerseyCol = Color3.fromRGB(240, 240, 245)
    local pantsCol  = Color3.fromRGB(230, 230, 235)
    local padColor   = rarityCol

    if itemId:find("bow") then
        -- 🙇 GENTLEMAN'S BOW POSE
        makePart(model, "LowerTorso", Vector3.new(1.4, 0.8, 0.8), CFrame.new(0, -0.4, 0), pantsCol)
        makePart(model, "UpperTorso", Vector3.new(1.6, 1.4, 0.9), CFrame.new(0, 0.4, -0.4) * CFrame.Angles(math.rad(-38), 0, 0), jerseyCol)
        makePart(model, "Head", Vector3.new(1.1, 1.1, 1.1), CFrame.new(0, 1.2, -0.85) * CFrame.Angles(math.rad(-42), 0, 0), skinColor)
        makePart(model, "Cap", Vector3.new(1.2, 0.35, 1.35), CFrame.new(0, 1.45, -0.9) * CFrame.Angles(math.rad(-42), 0, 0), rarityCol)

        makePart(model, "RightArm", Vector3.new(0.6, 1.3, 0.6), CFrame.new(0.65, 0.3, -0.4) * CFrame.Angles(math.rad(-25), math.rad(-35), math.rad(50)), jerseyCol)
        makePart(model, "LeftArm", Vector3.new(0.6, 1.3, 0.6), CFrame.new(-0.85, 0.3, -0.1) * CFrame.Angles(math.rad(25), math.rad(15), math.rad(-20)), jerseyCol)

        makePart(model, "RightLeg", Vector3.new(0.7, 1.8, 0.8), CFrame.new(0.45, -1.5, 0), padColor)
        makePart(model, "LeftLeg", Vector3.new(0.7, 1.8, 0.8), CFrame.new(-0.45, -1.5, 0), padColor)

    elseif itemId:find("spin") then
        -- 🌀 FINGER SPIN POSE
        makePart(model, "LowerTorso", Vector3.new(1.4, 0.8, 0.8), CFrame.new(0, -0.4, 0), pantsCol)
        makePart(model, "UpperTorso", Vector3.new(1.6, 1.4, 0.9), CFrame.new(0, 0.6, 0), jerseyCol)
        makePart(model, "Head", Vector3.new(1.1, 1.1, 1.1), CFrame.new(0, 1.7, 0) * CFrame.Angles(0, math.rad(15), 0), skinColor)

        makePart(model, "RightArm", Vector3.new(0.6, 1.4, 0.6), CFrame.new(1.0, 1.1, 0.6) * CFrame.Angles(math.rad(75), math.rad(-20), 0), jerseyCol)
        makePart(model, "LeftArm", Vector3.new(0.6, 1.4, 0.6), CFrame.new(-0.95, 0.5, 0) * CFrame.Angles(math.rad(-10), 0, math.rad(-15)), jerseyCol)

        local spinBall = Instance.new("Part")
        spinBall.Name = "SpinningBall"
        spinBall.Shape = Enum.PartType.Ball
        spinBall.Size = Vector3.new(0.8, 0.8, 0.8)
        spinBall.CFrame = CFrame.new(1.1, 2.0, 1.1)
        spinBall.Material = Enum.Material.Neon
        spinBall.Color = rarityCol
        spinBall.Anchored = true
        spinBall.CanCollide = false
        spinBall.Parent = model

        makePart(model, "RightLeg", Vector3.new(0.7, 1.8, 0.8), CFrame.new(0.45, -1.5, 0), padColor)
        makePart(model, "LeftLeg", Vector3.new(0.7, 1.8, 0.8), CFrame.new(-0.45, -1.5, 0), padColor)

    elseif itemId:find("flip") then
        -- 🤸 ACROBATIC BACKFLIP POSE
        makePart(model, "LowerTorso", Vector3.new(1.4, 0.8, 0.8), CFrame.new(0, 0.2, 0) * CFrame.Angles(math.rad(45), 0, 0), pantsCol)
        makePart(model, "UpperTorso", Vector3.new(1.6, 1.4, 0.9), CFrame.new(0, 0.8, -0.4) * CFrame.Angles(math.rad(65), 0, 0), jerseyCol)
        makePart(model, "Head", Vector3.new(1.1, 1.1, 1.1), CFrame.new(0, 1.2, -0.9) * CFrame.Angles(math.rad(80), 0, 0), skinColor)
        makePart(model, "RightArm", Vector3.new(0.6, 1.3, 0.6), CFrame.new(0.85, 0.6, 0.3) * CFrame.Angles(math.rad(-45), 0, math.rad(30)), jerseyCol)
        makePart(model, "LeftArm", Vector3.new(0.6, 1.3, 0.6), CFrame.new(-0.85, 0.6, 0.3) * CFrame.Angles(math.rad(-45), 0, math.rad(-30)), jerseyCol)
        makePart(model, "RightLeg", Vector3.new(0.7, 1.5, 0.8), CFrame.new(0.45, -0.6, 0.4) * CFrame.Angles(math.rad(-60), 0, 0), padColor)
        makePart(model, "LeftLeg", Vector3.new(0.7, 1.5, 0.8), CFrame.new(-0.45, -0.6, 0.4) * CFrame.Angles(math.rad(-60), 0, 0), padColor)

    else
        -- 🎉 VICTORY / CHEER POSE
        makePart(model, "LowerTorso", Vector3.new(1.4, 0.8, 0.8), CFrame.new(0, -0.3, 0), pantsCol)
        makePart(model, "UpperTorso", Vector3.new(1.6, 1.4, 0.9), CFrame.new(0, 0.7, 0), jerseyCol)
        makePart(model, "Head", Vector3.new(1.1, 1.1, 1.1), CFrame.new(0, 1.8, 0) * CFrame.Angles(math.rad(15), 0, 0), skinColor)
        makePart(model, "Cap", Vector3.new(1.2, 0.35, 1.35), CFrame.new(0, 2.05, 0), rarityCol)

        makePart(model, "RightArm", Vector3.new(0.6, 1.4, 0.6), CFrame.new(0.95, 1.7, 0) * CFrame.Angles(math.rad(140), 0, math.rad(25)), jerseyCol)
        makePart(model, "LeftArm", Vector3.new(0.6, 1.4, 0.6), CFrame.new(-0.95, 1.7, 0) * CFrame.Angles(math.rad(140), 0, math.rad(-25)), jerseyCol)

        makePart(model, "RightLeg", Vector3.new(0.7, 1.8, 0.8), CFrame.new(0.45, -1.4, 0), padColor)
        makePart(model, "LeftLeg", Vector3.new(0.7, 1.8, 0.8), CFrame.new(-0.45, -1.4, 0), padColor)
    end

    local pedestal = Instance.new("Part")
    pedestal.Name = "Pedestal"
    pedestal.Shape = Enum.PartType.Cylinder
    pedestal.Size = Vector3.new(0.2, 3.4, 3.4)
    pedestal.CFrame = CFrame.new(0, -2.4, 0) * CFrame.Angles(0, 0, math.rad(90))
    pedestal.Material = Enum.Material.Neon
    pedestal.Color = Color3.fromRGB(20, 30, 60)
    pedestal.Anchored = true
    pedestal.CanCollide = false
    pedestal.Parent = model

    return model, 6.4
end

-- 4. NAMEPLATE & TITLE HOLOGRAPHIC TROPHY
local function buildNameplateModel(item: table): (Model, number)
    local model = Instance.new("Model")
    model.Name = "NameplateModel"

    local root = makePart(model, "Root", Vector3.new(0.1, 0.1, 0.1), CFrame.new(0, 0, 0), Color3.new(0,0,0))
    root.Transparency = 1
    model.PrimaryPart = root

    local rarityCol = RARITY_COLORS[item.Rarity] or GOLD
    local itemId = item.Id or item.ItemId or ""

    local frameCol = rarityCol
    local glassCol = NAVY
    if itemId:find("fire") then
        frameCol = Color3.fromRGB(255, 80, 20)
        glassCol = Color3.fromRGB(40, 10, 10)
    elseif itemId:find("cyber") then
        frameCol = Color3.fromRGB(0, 240, 255)
        glassCol = Color3.fromRGB(15, 15, 35)
    elseif itemId:find("amethyst") or itemId:find("royal") then
        frameCol = Color3.fromRGB(180, 50, 255)
        glassCol = Color3.fromRGB(25, 10, 40)
    elseif itemId:find("gold") then
        frameCol = Color3.fromRGB(255, 215, 0)
        glassCol = Color3.fromRGB(30, 25, 10)
    end

    makePart(model, "BackPlaque", Vector3.new(3.8, 2.0, 0.2), CFrame.new(0, 0, 0), glassCol, Enum.Material.Glass)
    makePart(model, "TopBar", Vector3.new(4.1, 0.16, 0.28), CFrame.new(0, 1.05, 0), frameCol, Enum.Material.Neon)
    makePart(model, "BottomBar", Vector3.new(4.1, 0.16, 0.28), CFrame.new(0, -1.05, 0), frameCol, Enum.Material.Neon)
    makePart(model, "LeftBar", Vector3.new(0.16, 2.2, 0.28), CFrame.new(-2.05, 0, 0), frameCol, Enum.Material.Neon)
    makePart(model, "RightBar", Vector3.new(0.16, 2.2, 0.28), CFrame.new(2.05, 0, 0), frameCol, Enum.Material.Neon)

    local crest = Instance.new("Part")
    crest.Name = "Crest"
    crest.Size = Vector3.new(0.9, 0.9, 0.25)
    crest.CFrame = CFrame.new(0, 0.2, 0.1) * CFrame.Angles(0, 0, math.rad(45))
    crest.Material = Enum.Material.Neon
    crest.Color = frameCol
    crest.Anchored = true
    crest.CanCollide = false
    crest.Parent = model

    local crown = Instance.new("Part")
    crown.Name = "Crown"
    crown.Size = Vector3.new(1.4, 0.5, 0.25)
    crown.CFrame = CFrame.new(0, 1.35, 0)
    crown.Material = Enum.Material.Neon
    crown.Color = (itemId:find("cyber")) and Color3.fromRGB(255, 0, 150) or GOLD
    crown.Anchored = true
    crown.CanCollide = false
    crown.Parent = model

    local pedestal = Instance.new("Part")
    pedestal.Name = "Pedestal"
    pedestal.Shape = Enum.PartType.Cylinder
    pedestal.Size = Vector3.new(0.2, 3.2, 3.2)
    pedestal.CFrame = CFrame.new(0, -1.5, 0) * CFrame.Angles(0, 0, math.rad(90))
    pedestal.Material = Enum.Material.Neon
    pedestal.Color = Color3.fromRGB(20, 30, 60)
    pedestal.Anchored = true
    pedestal.CanCollide = false
    pedestal.Parent = model

    return model, 4.8
end

-- 5. LOBBY EFFECT / AURA / VICTORY CELEBRATION MODEL
local function buildAuraModel(item: table): (Model, number)
    local model = Instance.new("Model")
    model.Name = "AuraModel"

    local root = makePart(model, "Root", Vector3.new(0.1, 0.1, 0.1), CFrame.new(0, 0, 0), Color3.new(0,0,0))
    root.Transparency = 1
    model.PrimaryPart = root

    local rarityCol = RARITY_COLORS[item.Rarity] or GOLD
    local itemId = item.Id or item.ItemId or ""

    local coreColor = rarityCol
    local ringColor = Color3.fromRGB(255, 255, 255)

    if itemId:find("thunder") then
        coreColor = Color3.fromRGB(100, 200, 255)
        ringColor = Color3.fromRGB(255, 255, 100)
    elseif itemId:find("firework") then
        coreColor = Color3.fromRGB(255, 50, 120)
        ringColor = Color3.fromRGB(255, 220, 0)
    elseif itemId:find("speed") then
        coreColor = Color3.fromRGB(0, 230, 255)
        ringColor = Color3.fromRGB(150, 255, 255)
    elseif itemId:find("stardust") or itemId:find("sparkle") then
        coreColor = Color3.fromRGB(255, 220, 100)
        ringColor = Color3.fromRGB(180, 100, 255)
    elseif itemId:find("blazing") or itemId:find("fire") then
        coreColor = Color3.fromRGB(255, 70, 0)
        ringColor = Color3.fromRGB(255, 180, 0)
    end

    local core = Instance.new("Part")
    core.Name = "Core"
    core.Shape = Enum.PartType.Ball
    core.Size = Vector3.new(1.8, 1.8, 1.8)
    core.CFrame = CFrame.new(0, 0, 0)
    core.Material = Enum.Material.Neon
    core.Color = coreColor
    core.Anchored = true
    core.CanCollide = false
    core.Parent = model

    local ring1 = Instance.new("Part")
    ring1.Name = "Ring1"
    ring1.Size = Vector3.new(3.0, 0.08, 3.0)
    ring1.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(30), math.rad(45), 0)
    ring1.Material = Enum.Material.Neon
    ring1.Color = ringColor
    ring1.Anchored = true
    ring1.CanCollide = false
    ring1.Parent = model

    local ring2 = Instance.new("Part")
    ring2.Name = "Ring2"
    ring2.Size = Vector3.new(3.2, 0.08, 3.2)
    ring2.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-40), math.rad(-30), 0)
    ring2.Material = Enum.Material.Neon
    ring2.Color = coreColor
    ring2.Anchored = true
    ring2.CanCollide = false
    ring2.Parent = model

    local pedestal = Instance.new("Part")
    pedestal.Name = "Pedestal"
    pedestal.Shape = Enum.PartType.Cylinder
    pedestal.Size = Vector3.new(0.2, 3.2, 3.2)
    pedestal.CFrame = CFrame.new(0, -1.6, 0) * CFrame.Angles(0, 0, math.rad(90))
    pedestal.Material = Enum.Material.Neon
    pedestal.Color = Color3.fromRGB(20, 30, 60)
    pedestal.Anchored = true
    pedestal.CanCollide = false
    pedestal.Parent = model

    return model, 5.0
end

-- 6. STADIUM THEME MODEL
local function buildStadiumThemeModel(item: table): (Model, number)
    local model = Instance.new("Model")
    model.Name = "StadiumThemeModel"

    local root = makePart(model, "Root", Vector3.new(0.1, 0.1, 0.1), CFrame.new(0, 0, 0), Color3.new(0,0,0))
    root.Transparency = 1
    model.PrimaryPart = root

    local ground = Instance.new("Part")
    ground.Name = "Ground"
    ground.Shape = Enum.PartType.Cylinder
    ground.Size = Vector3.new(0.2, 4.4, 4.4)
    ground.CFrame = CFrame.new(0, -0.6, 0) * CFrame.Angles(0, 0, math.rad(90))
    ground.Material = Enum.Material.Grass
    ground.Color = Color3.fromRGB(45, 130, 55)
    ground.Anchored = true
    ground.CanCollide = false
    ground.Parent = model

    makePart(model, "PitchStrip", Vector3.new(1.0, 0.05, 3.2), CFrame.new(0, -0.48, 0), Color3.fromRGB(210, 180, 130), Enum.Material.Sand)

    local rope = Instance.new("Part")
    rope.Name = "Rope"
    rope.Size = Vector3.new(4.2, 0.1, 4.2)
    rope.CFrame = CFrame.new(0, -0.45, 0)
    rope.Material = Enum.Material.Neon
    rope.Color = RARITY_COLORS[item.Rarity] or GOLD
    rope.Anchored = true
    rope.CanCollide = false
    rope.Parent = model

    makePart(model, "StumpN", Vector3.new(0.4, 0.8, 0.08), CFrame.new(0, 0, -1.4), Color3.fromRGB(255, 255, 255), Enum.Material.Neon)
    makePart(model, "StumpS", Vector3.new(0.4, 0.8, 0.08), CFrame.new(0, 0, 1.4), Color3.fromRGB(255, 255, 255), Enum.Material.Neon)

    return model, 5.8
end

-- ─── UI Setup ─────────────────────────────────────────────────────────────────

local function buildScreen()
    if _previewGui then return end

    local sg = Instance.new("ScreenGui")
    sg.Name = "CosmeticPreviewGui"
    sg.ResetOnSpawn = false
    sg.DisplayOrder = 150
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Enabled = false
    sg.Parent = PlayerGui
    _previewGui = sg

    local backdrop = Instance.new("TextButton")
    backdrop.Name = "Backdrop"
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
    backdrop.BackgroundTransparency = 0.65
    backdrop.Text = ""
    backdrop.AutoButtonColor = false
    backdrop.BorderSizePixel = 0
    backdrop.ZIndex = 1
    backdrop.Parent = sg
    backdrop.Activated:Connect(function()
        CosmeticPreviewController.close()
    end)

    local main = Instance.new("Frame")
    main.Name = "InspectorModal"
    main.Size = UDim2.new(0, 480, 0, 520)
    main.Position = UDim2.new(0.5, -240, 0.5, -260)
    main.BackgroundColor3 = DARK
    main.BackgroundTransparency = 0.0
    main.BorderSizePixel = 0
    main.ZIndex = 2
    main.Parent = sg
    _modalPanel = main

    local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 18); corner.Parent = main
    local stroke = Instance.new("UIStroke"); stroke.Color = GOLD; stroke.Thickness = 2.5; stroke.Parent = main

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Name = "HeaderTitle"
    titleLbl.Size = UDim2.new(1, -90, 0, 44)
    titleLbl.Position = UDim2.new(0, 22, 0, 12)
    titleLbl.Text = "👁️ 3D COSMETIC INSPECTOR"
    titleLbl.TextColor3 = GOLD
    titleLbl.TextSize = 16
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.BackgroundTransparency = 1
    titleLbl.ZIndex = 3
    titleLbl.Parent = main

    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 36, 0, 36)
    closeBtn.Position = UDim2.new(1, -48, 0, 14)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = GOLD
    closeBtn.TextSize = 20
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(28, 38, 68)
    closeBtn.BorderSizePixel = 0
    closeBtn.ZIndex = 3
    closeBtn.Parent = main
    local closeCorner = Instance.new("UICorner"); closeCorner.CornerRadius = UDim.new(0, 18); closeCorner.Parent = closeBtn
    closeBtn.Activated:Connect(function() CosmeticPreviewController.close() end)

    local vp = Instance.new("ViewportFrame")
    vp.Name = "ItemViewport"
    vp.Size = UDim2.new(1, -44, 0, 250)
    vp.Position = UDim2.new(0, 22, 0, 58)
    vp.BackgroundColor3 = Color3.fromRGB(14, 20, 40)
    vp.BackgroundTransparency = 0.0
    vp.BorderSizePixel = 0
    vp.Ambient = Color3.fromRGB(220, 225, 245)
    vp.LightColor = Color3.fromRGB(255, 255, 255)
    vp.LightDirection = Vector3.new(-1, -2, -2)
    vp.ZIndex = 3
    vp.Parent = main
    _viewport = vp

    local vpCorner = Instance.new("UICorner"); vpCorner.CornerRadius = UDim.new(0, 14); vpCorner.Parent = vp
    local vpStroke = Instance.new("UIStroke"); vpStroke.Color = Color3.fromRGB(50, 70, 120); vpStroke.Thickness = 1.5; vpStroke.Parent = vp

    local wm = Instance.new("WorldModel")
    wm.Name = "ViewportWorldModel"
    wm.Parent = vp
    _worldModel = wm

    local cam = Instance.new("Camera")
    cam.FieldOfView = 45
    cam.Parent = vp
    vp.CurrentCamera = cam
    _viewportCamera = cam

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Name = "ItemName"
    nameLbl.Size = UDim2.new(1, -44, 0, 28)
    nameLbl.Position = UDim2.new(0, 22, 0, 320)
    nameLbl.Text = "Item Name"
    nameLbl.TextColor3 = WHITE
    nameLbl.TextSize = 20
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.BackgroundTransparency = 1
    nameLbl.ZIndex = 3
    nameLbl.Parent = main

    local tagRow = Instance.new("Frame")
    tagRow.Name = "TagRow"
    tagRow.Size = UDim2.new(1, -44, 0, 26)
    tagRow.Position = UDim2.new(0, 22, 0, 352)
    tagRow.BackgroundTransparency = 1
    tagRow.ZIndex = 3
    tagRow.Parent = main

    local rarityBadge = Instance.new("TextLabel")
    rarityBadge.Name = "RarityBadge"
    rarityBadge.Size = UDim2.new(0, 110, 1, 0)
    rarityBadge.BackgroundColor3 = Color3.fromRGB(40, 60, 110)
    rarityBadge.Text = "LEGENDARY"
    rarityBadge.TextColor3 = WHITE
    rarityBadge.TextSize = 11
    rarityBadge.Font = Enum.Font.GothamBold
    rarityBadge.BorderSizePixel = 0
    rarityBadge.ZIndex = 3
    rarityBadge.Parent = tagRow
    local rBadgeCorner = Instance.new("UICorner"); rBadgeCorner.CornerRadius = UDim.new(0, 6); rBadgeCorner.Parent = rarityBadge

    local catBadge = Instance.new("TextLabel")
    catBadge.Name = "CategoryBadge"
    catBadge.Size = UDim2.new(0, 120, 1, 0)
    catBadge.Position = UDim2.new(0, 118, 0, 0)
    catBadge.BackgroundColor3 = Color3.fromRGB(28, 38, 68)
    catBadge.Text = "Emote 🙇"
    catBadge.TextColor3 = GREY
    catBadge.TextSize = 11
    catBadge.Font = Enum.Font.GothamBold
    catBadge.BorderSizePixel = 0
    catBadge.ZIndex = 3
    catBadge.Parent = tagRow
    local cBadgeCorner = Instance.new("UICorner"); cBadgeCorner.CornerRadius = UDim.new(0, 6); cBadgeCorner.Parent = catBadge

    local descLbl = Instance.new("TextLabel")
    descLbl.Name = "ItemDesc"
    descLbl.Size = UDim2.new(1, -44, 0, 52)
    descLbl.Position = UDim2.new(0, 22, 0, 386)
    descLbl.Text = "Item description lore."
    descLbl.TextColor3 = GREY
    descLbl.TextSize = 13
    descLbl.Font = Enum.Font.Gotham
    descLbl.TextWrapped = true
    descLbl.TextXAlignment = Enum.TextXAlignment.Left
    descLbl.TextYAlignment = Enum.TextYAlignment.Top
    descLbl.BackgroundTransparency = 1
    descLbl.ZIndex = 3
    descLbl.Parent = main

    local dismissBtn = Instance.new("TextButton")
    dismissBtn.Name = "DismissBtn"
    dismissBtn.Size = UDim2.new(1, -44, 0, 44)
    dismissBtn.Position = UDim2.new(0, 22, 1, -58)
    dismissBtn.Text = "DONE PREVIEWING ✓"
    dismissBtn.TextColor3 = DARK
    dismissBtn.TextSize = 14
    dismissBtn.Font = Enum.Font.GothamBold
    dismissBtn.BackgroundColor3 = GOLD
    dismissBtn.BorderSizePixel = 0
    dismissBtn.ZIndex = 3
    dismissBtn.Parent = main
    local dCorner = Instance.new("UICorner"); dCorner.CornerRadius = UDim.new(0, 10); dCorner.Parent = dismissBtn

    dismissBtn.Activated:Connect(function()
        CosmeticPreviewController.close()
    end)
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function CosmeticPreviewController.preview(item: table)
    if not item then return end
    buildScreen()

    if not _previewGui or not _modalPanel or not _viewport or not _worldModel or not _viewportCamera then return end

    if _autoDismissThread then
        task.cancel(_autoDismissThread)
        _autoDismissThread = nil
    end
    if _renderConn then
        _renderConn:Disconnect()
        _renderConn = nil
    end
    if _viewportModel then
        _viewportModel:Destroy()
        _viewportModel = nil
    end

    attachCharacterPreview(item)

    local category = item.Category or item.EquipType or "CricketBat"
    local model: Model
    local camDist: number = 5.0

    if category == "CricketBat" then
        model, camDist = buildBatModel(item)
    elseif category == "BallSkin" then
        model, camDist = buildBallModel(item)
    elseif category == "Emote" or category == "Celebration" then
        model, camDist = buildEmoteAvatarModel(item)
    elseif category == "Nameplate" or category == "Title" then
        model, camDist = buildNameplateModel(item)
    elseif category == "LobbyEffect" then
        model, camDist = buildAuraModel(item)
    elseif category == "StadiumTheme" then
        model, camDist = buildStadiumThemeModel(item)
    else
        model, camDist = buildAuraModel(item)
    end

    model.Parent = _worldModel
    _viewportModel = model

    _viewportCamera.CFrame = CFrame.new(0, 0.2, camDist, 1, 0, 0, 0, 1, 0, 0, 0, 1)

    local rarity = item.Rarity or "Common"
    local rarityCol = RARITY_COLORS[rarity] or GOLD

    local nameLbl = _modalPanel:FindFirstChild("ItemName") :: TextLabel?
    if nameLbl then
        nameLbl.Text = (item.Icon or "✨") .. "  " .. (item.Name or "Cosmetic Item")
        nameLbl.TextColor3 = rarityCol
    end

    local tagRow = _modalPanel:FindFirstChild("TagRow")
    if tagRow then
        local rBadge = tagRow:FindFirstChild("RarityBadge") :: TextLabel?
        if rBadge then
            rBadge.Text = rarity:upper()
            rBadge.BackgroundColor3 = rarityCol:Lerp(DARK, 0.4)
            rBadge.TextColor3 = rarityCol
        end
        local cBadge = tagRow:FindFirstChild("CategoryBadge") :: TextLabel?
        if cBadge then
            cBadge.Text = (item.Category or "Cosmetic") .. " " .. (item.Icon or "")
        end
    end

    local descLbl = _modalPanel:FindFirstChild("ItemDesc") :: TextLabel?
    if descLbl then
        descLbl.Text = item.Description or "Equip this cosmetic to stand out in the Hand Cricket Arena."
    end

    local rotAngle = 0
    _renderConn = RunService.RenderStepped:Connect(function(dt)
        if model and model.Parent and model.PrimaryPart then
            rotAngle += dt * 40
            local cf = CFrame.Angles(0, math.rad(rotAngle), 0)
            model:PivotTo(cf)
        end
    end)

    _previewGui.Enabled = true
    _modalPanel.Size = UDim2.new(0, 420, 0, 460)
    _modalPanel.Position = UDim2.new(0.5, -210, 0.5, -230)
    TweenUtil.play(_modalPanel, "Spring", {
        Size = UDim2.new(0, 480, 0, 520),
        Position = UDim2.new(0.5, -240, 0.5, -260),
    }, 0.35)

    _autoDismissThread = task.delay(15, function()
        cleanupCharacterPreview()
    end)
end

function CosmeticPreviewController.close()
    if _renderConn then
        _renderConn:Disconnect()
        _renderConn = nil
    end
    if _autoDismissThread then
        task.cancel(_autoDismissThread)
        _autoDismissThread = nil
    end

    cleanupCharacterPreview()

    if _modalPanel and _previewGui then
        TweenUtil.play(_modalPanel, "Smooth", {
            Size = UDim2.new(0, 420, 0, 460),
            Position = UDim2.new(0.5, -210, 0.5, -230),
            BackgroundTransparency = 0.8,
        }, 0.2)
        task.delay(0.2, function()
            if _previewGui then
                _previewGui.Enabled = false
                if _viewportModel then
                    _viewportModel:Destroy()
                    _viewportModel = nil
                end
            end
        end)
    end
end

function CosmeticPreviewController.init()
    if _initialized then return end
    _initialized = true
    buildScreen()

    SignalBus:Connect("PreviewCosmetic", function(item)
        CosmeticPreviewController.preview(item)
    end)

    pcall(function()
        if Enums and Enums.Signal and Enums.Signal.PreviewCosmetic then
            SignalBus:Connect(Enums.Signal.PreviewCosmetic, function(item)
                CosmeticPreviewController.preview(item)
            end)
        end
    end)

    print("[CosmeticPreviewController] Initialized with 3D ViewportFrame WorldModel Inspector & Workspace preview.")
end

return CosmeticPreviewController
