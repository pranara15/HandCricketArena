--[[
    CosmeticApplierManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 6: Authoritative in-game cosmetic applicator.

    RESPONSIBILITIES:
      • Dynamically equips and renders ALL equipped cosmetic items on
        player avatars across both the Lobby and active Matches:
          1. Player Effects / Auras (Blazing Steps 🔥, Speed Trail 💨, Stardust ✨, etc.)
          2. 3D Cricket Bats (Holstered on back in lobby, wielded in match)
          3. Overhead Title badges & Nameplate frame borders
          4. Match ball skins & celebration triggers
      • Handles CharacterAdded respawns and real-time Inventory equip/unequip events.
      • Replicates cleanly to all clients across the server.

    Location in Studio: ServerScriptService > Managers > CosmeticApplierManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local Debris            = game:GetService("Debris")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local CosmeticApplierManager = {}

-- ─── Color Palette & Constants ────────────────────────────────────────────────
local GOLD  = Color3.fromRGB(255, 215, 0)
local DARK  = Color3.fromRGB(10, 14, 30)
local NAVY  = Color3.fromRGB(16, 24, 52)
local WHITE = Color3.fromRGB(255, 255, 255)

local RARITY_COLORS = {
    Common    = Color3.fromRGB(180, 180, 190),
    Rare      = Color3.fromRGB(60, 160, 255),
    Epic      = Color3.fromRGB(180, 80, 255),
    Legendary = Color3.fromRGB(255, 140, 20),
    Mythic    = Color3.fromRGB(255, 40, 90),
}

-- ─── Utility Helpers ──────────────────────────────────────────────────────────
local function clearOldCosmetics(character: Model)
    local toDestroy = {}
    for _, child in ipairs(character:GetChildren()) do
        if child.Name:find("HCA_Cosmetic") or child.Name == "HCA_LobbyBat" or child.Name == "HCA_TitleNameplate" or child.Name == "CricketBall" then
            table.insert(toDestroy, child)
        end
    end
    for _, descendant in ipairs(character:GetDescendants()) do
        if descendant.Name:find("HCA_Effect_") then
            table.insert(toDestroy, descendant)
        end
    end
    for _, obj in ipairs(toDestroy) do
        pcall(function() obj:Destroy() end)
    end
end

-- ─── 1. Player Effects / Auras / Trails / Footsteps (LobbyEffect) ─────────────
local function applyLobbyEffect(character: Model, effectId: string)
    if not effectId or effectId == "" then return end

    local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
    local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") :: BasePart?
    if not hrp and not torso then return end
    local rootPart = hrp or torso

    local leftFoot = character:FindFirstChild("LeftFoot") or character:FindFirstChild("LeftLowerLeg") or character:FindFirstChild("Left Leg") :: BasePart?
    local rightFoot = character:FindFirstChild("RightFoot") or character:FindFirstChild("RightLowerLeg") or character:FindFirstChild("Right Leg") :: BasePart?

    local effectContainer = Instance.new("Folder")
    effectContainer.Name = "HCA_Cosmetic_Effect"
    effectContainer.Parent = character

    if effectId == "effect_blazing_steps" or effectId == "effect_fire_trail" then
        -- 🔥 BLAZING STEPS / FIRE TRAIL: Scorching flames at feet + heat embers + glow
        local function attachFireToPart(part: BasePart, name: string)
            local fire = Instance.new("Fire")
            fire.Name = "HCA_Effect_Fire_" .. name
            fire.Heat = 2.5
            fire.Size = 1.6
            fire.Color = Color3.fromRGB(255, 90, 10)
            fire.SecondaryColor = Color3.fromRGB(255, 220, 30)
            fire.Parent = part

            local att = Instance.new("Attachment")
            att.Name = "HCA_Effect_Att_" .. name
            att.Position = Vector3.new(0, -0.5, 0)
            att.Parent = part

            local pe = Instance.new("ParticleEmitter")
            pe.Name = "HCA_Effect_Flames"
            pe.Texture = "rbxasset://textures/particles/fire_main.dds"
            pe.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 240, 80)),
                ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 90, 10)),
                ColorSequenceKeypoint.new(1.0, Color3.fromRGB(140, 20, 0)),
            })
            pe.Size = NumberSequence.new({
                NumberSequenceKeypoint.new(0.0, 0.4),
                NumberSequenceKeypoint.new(0.5, 0.25),
                NumberSequenceKeypoint.new(1.0, 0.0),
            })
            pe.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0.0, 0.1),
                NumberSequenceKeypoint.new(0.7, 0.4),
                NumberSequenceKeypoint.new(1.0, 1.0),
            })
            pe.Lifetime = NumberRange.new(0.4, 0.7)
            pe.Speed = NumberRange.new(0.8, 1.8)
            pe.SpreadAngle = Vector2.new(20, 20)
            pe.Acceleration = Vector3.new(0, 3.0, 0)
            pe.LightEmission = 0.4
            pe.Rate = 18
            pe.Parent = att
        end

        if leftFoot then attachFireToPart(leftFoot, "Left") end
        if rightFoot then attachFireToPart(rightFoot, "Right") end
        if not leftFoot and not rightFoot and rootPart then attachFireToPart(rootPart, "Root") end

        -- Ground heat light
        local light = Instance.new("PointLight")
        light.Name = "HCA_Effect_FireLight"
        light.Color = Color3.fromRGB(255, 110, 20)
        light.Brightness = 0.25
        light.Range = 6
        light.Parent = rootPart

    elseif effectId == "effect_speed" then
        -- 💨 SPEED TRAIL: Dual-ribbon electric cyan trail + rushing wind motes
        local targetTorso = torso or rootPart
        local att0 = Instance.new("Attachment")
        att0.Name = "HCA_Effect_Speed0"
        att0.Position = Vector3.new(0, 1.0, 0.2)
        att0.Parent = targetTorso

        local att1 = Instance.new("Attachment")
        att1.Name = "HCA_Effect_Speed1"
        att1.Position = Vector3.new(0, -1.0, 0.2)
        att1.Parent = targetTorso

        local trail = Instance.new("Trail")
        trail.Name = "HCA_Effect_Trail"
        trail.Attachment0 = att0
        trail.Attachment1 = att1
        trail.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, Color3.fromRGB(0, 240, 255)),
            ColorSequenceKeypoint.new(0.6, Color3.fromRGB(50, 140, 255)),
            ColorSequenceKeypoint.new(1.0, Color3.fromRGB(200, 255, 255)),
        })
        trail.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0.0, 0.2),
            NumberSequenceKeypoint.new(0.7, 0.5),
            NumberSequenceKeypoint.new(1.0, 1.0),
        })
        trail.Lifetime = 0.45
        trail.LightEmission = 0.4
        trail.MinLength = 0.05
        trail.FaceCamera = true
        trail.Parent = targetTorso

        local windMotes = Instance.new("ParticleEmitter")
        windMotes.Name = "HCA_Effect_WindMotes"
        windMotes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        windMotes.Color = ColorSequence.new(Color3.fromRGB(180, 245, 255), Color3.fromRGB(0, 230, 255))
        windMotes.Size = NumberSequence.new(0.25, 0.0)
        windMotes.Lifetime = NumberRange.new(0.3, 0.6)
        windMotes.Speed = NumberRange.new(2.0, 5.0)
        windMotes.SpreadAngle = Vector2.new(15, 15)
        windMotes.LightEmission = 0.35
        windMotes.Rate = 16
        windMotes.Parent = att0

        local cyanLight = Instance.new("PointLight")
        cyanLight.Name = "HCA_Effect_SpeedLight"
        cyanLight.Color = Color3.fromRGB(0, 220, 255)
        cyanLight.Brightness = 0.25
        cyanLight.Range = 6
        cyanLight.Parent = targetTorso

    elseif effectId == "effect_stardust" or effectId == "effect_sparkle_aura" then
        -- ✨ STARDUST / SPARKLE AURA: Celestial sparkle aura + orbiting star cloud
        local targetTorso = torso or rootPart

        local sparkles = Instance.new("Sparkles")
        sparkles.Name = "HCA_Effect_StardustSparkles"
        sparkles.SparkleColor = Color3.fromRGB(240, 180, 255)
        sparkles.Parent = targetTorso

        local att = Instance.new("Attachment")
        att.Name = "HCA_Effect_StardustAtt"
        att.Position = Vector3.new(0, 0.3, 0)
        att.Parent = targetTorso

        local stars = Instance.new("ParticleEmitter")
        stars.Name = "HCA_Effect_Stars"
        stars.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        stars.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 230, 120)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(180, 120, 255)),
            ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 255, 255)),
        })
        stars.Size = NumberSequence.new({
            NumberSequenceKeypoint.new(0.0, 0.25),
            NumberSequenceKeypoint.new(0.5, 0.45),
            NumberSequenceKeypoint.new(1.0, 0.0),
        })
        stars.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0.0, 0.4),
            NumberSequenceKeypoint.new(0.5, 0.1),
            NumberSequenceKeypoint.new(1.0, 1.0),
        })
        stars.Lifetime = NumberRange.new(1.0, 2.0)
        stars.Speed = NumberRange.new(0.5, 1.8)
        stars.SpreadAngle = Vector2.new(180, 180)
        stars.RotSpeed = NumberRange.new(-60, 60)
        stars.LightEmission = 0.4
        stars.Rate = 20
        stars.Parent = att

        local glow = Instance.new("PointLight")
        glow.Name = "HCA_Effect_StardustLight"
        glow.Color = Color3.fromRGB(220, 180, 255)
        glow.Brightness = 0.2
        glow.Range = 6
        glow.Parent = targetTorso

    elseif effectId == "effect_golden_dust" then
        -- 🪙 GOLDEN DUST: Pure gold swirl sparkles and dust
        local targetPart = rootPart

        local sparkles = Instance.new("Sparkles")
        sparkles.Name = "HCA_Effect_GoldSparkles"
        sparkles.SparkleColor = Color3.fromRGB(255, 215, 0)
        sparkles.Parent = targetPart

        local att = Instance.new("Attachment")
        att.Name = "HCA_Effect_GoldAtt"
        att.Position = Vector3.new(0, -0.6, 0)
        att.Parent = targetPart

        local goldDust = Instance.new("ParticleEmitter")
        goldDust.Name = "HCA_Effect_GoldDust"
        goldDust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        goldDust.Color = ColorSequence.new(Color3.fromRGB(255, 215, 0), Color3.fromRGB(255, 170, 0))
        goldDust.Size = NumberSequence.new(0.28, 0.0)
        goldDust.Lifetime = NumberRange.new(0.6, 1.2)
        goldDust.Speed = NumberRange.new(0.8, 2.5)
        goldDust.SpreadAngle = Vector2.new(90, 90)
        goldDust.LightEmission = 0.4
        goldDust.Rate = 18
        goldDust.Parent = att

        local goldLight = Instance.new("PointLight")
        goldLight.Name = "HCA_Effect_GoldLight"
        goldLight.Color = Color3.fromRGB(255, 215, 0)
        goldLight.Brightness = 0.2
        goldLight.Range = 6
        goldLight.Parent = targetPart
    end
end

-- ─── 2. 3D Cricket Bat Builder & Holster ──────────────────────────────────────
local function createBatModel(batId: string): Model
    local batModel = Instance.new("Model")
    batModel.Name  = "CricketBat"

    local isFlame = batId:find("flame") or batId:find("fire")
    local isGold  = batId:find("golden") or batId:find("gold")
    local isNeon  = batId:find("neon") or batId:find("blaster")

    local bladeColor = isFlame and Color3.fromRGB(255, 70, 15)
        or (isGold and Color3.fromRGB(255, 215, 0)
        or (isNeon and Color3.fromRGB(0, 240, 255)
        or Color3.fromRGB(232, 208, 165)))

    local bladeMat = (isFlame or isNeon) and Enum.Material.Neon
        or (isGold and Enum.Material.Metal
        or Enum.Material.Wood)

    -- Handle (Grip)
    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = Vector3.new(0.28, 1.2, 0.28)
    handle.Material = Enum.Material.Fabric
    handle.Color = isGold and Color3.fromRGB(30, 25, 15) or Color3.fromRGB(240, 240, 240)
    handle.CanCollide = false
    handle.Massless = true
    handle.Parent = batModel
    batModel.PrimaryPart = handle

    -- Blade
    local blade = Instance.new("Part")
    blade.Name = "Blade"
    blade.Size = Vector3.new(0.35, 2.4, 0.7)
    blade.Material = bladeMat
    blade.Color = bladeColor
    blade.CanCollide = false
    blade.Massless = true
    blade.Parent = batModel

    -- Trim Spine
    local trim = Instance.new("Part")
    trim.Name = "Trim"
    trim.Size = Vector3.new(0.37, 2.2, 0.15)
    trim.Material = Enum.Material.SmoothPlastic
    trim.Color = isFlame and Color3.fromRGB(255, 220, 50) or (isNeon and Color3.fromRGB(200, 255, 255) or GOLD)
    trim.CanCollide = false
    trim.Massless = true
    trim.Parent = batModel

    blade.CFrame = handle.CFrame * CFrame.new(0, -1.6, 0)
    trim.CFrame  = blade.CFrame * CFrame.new(0, 0, 0.28)

    local weldBlade = Instance.new("WeldConstraint")
    weldBlade.Part0 = handle; weldBlade.Part1 = blade; weldBlade.Parent = handle

    local weldTrim = Instance.new("WeldConstraint")
    weldTrim.Part0 = blade; weldTrim.Part1 = trim; weldTrim.Parent = blade

    -- Extra VFX for Flame / Neon Bat
    if isFlame then
        local fire = Instance.new("Fire")
        fire.Name = "BladeFire"
        fire.Heat = 2.5
        fire.Size = 1.4
        fire.Color = Color3.fromRGB(255, 90, 10)
        fire.SecondaryColor = Color3.fromRGB(255, 220, 0)
        fire.Parent = blade
    elseif isNeon then
        local pulseLight = Instance.new("PointLight")
        pulseLight.Color = Color3.fromRGB(0, 220, 255)
        pulseLight.Range = 5
        pulseLight.Brightness = 0.2
        pulseLight.Parent = blade
    end

    return batModel
end

local function applyLobbyBat(character: Model, batId: string)
    local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") :: BasePart?
    if not torso then return end

    local batModel = createBatModel(batId or "bat_golden")
    batModel.Name = "HCA_LobbyBat"
    batModel.Parent = character

    local handle = batModel.PrimaryPart or batModel:FindFirstChild("Handle") :: BasePart?
    if handle then
        -- Holster diagonally on character's back
        handle.CFrame = torso.CFrame * CFrame.new(0, 0.35, 0.65) * CFrame.Angles(0, 0, math.rad(45)) * CFrame.Angles(0, math.rad(180), 0)

        local weld = Instance.new("WeldConstraint")
        weld.Part0 = torso
        weld.Part1 = handle
        weld.Parent = handle
    end
end

-- ─── 3. Overhead Titles & Nameplate Frames ────────────────────────────────────
local function applyTitleAndNameplate(character: Model, titleId: string?, nameplateId: string?, player: Player)
    local head = character:FindFirstChild("Head") :: BasePart?
    if not head then return end

    local existing = head:FindFirstChild("HCA_TitleNameplate")
    if existing then existing:Destroy() end

    local bb = Instance.new("BillboardGui")
    bb.Name = "HCA_TitleNameplate"
    bb.Size = UDim2.new(0, 180, 0, 48)
    bb.StudsOffset = Vector3.new(0, 2.5, 0)
    bb.AlwaysOnTop = true
    bb.MaxDistance = 85
    bb.ResetOnSpawn = false
    bb.Parent = head

    local frameBg = Instance.new("Frame")
    frameBg.Name = "FrameBg"
    frameBg.Size = UDim2.new(1, 0, 1, 0)
    frameBg.BackgroundColor3 = Color3.fromRGB(10, 14, 28)
    frameBg.BackgroundTransparency = 0.65
    frameBg.BorderSizePixel = 0
    frameBg.Parent = bb

    local uic = Instance.new("UICorner")
    uic.CornerRadius = UDim.new(0, 10)
    uic.Parent = frameBg

    -- Border Style based on equipped Nameplate
    local borderCol = GOLD
    if nameplateId then
        if nameplateId:find("fire") then
            borderCol = Color3.fromRGB(255, 85, 20)
        elseif nameplateId:find("cyber") then
            borderCol = Color3.fromRGB(0, 240, 255)
        elseif nameplateId:find("amethyst") or nameplateId:find("royal") then
            borderCol = Color3.fromRGB(190, 60, 255)
        end
    end

    local stroke = Instance.new("UIStroke")
    stroke.Color = borderCol
    stroke.Thickness = 1.2
    stroke.Transparency = 0.55
    stroke.Parent = frameBg

    -- Title Label
    local titleText = ""
    local catalogItem = GameConfig.COSMETIC_CATALOG and GameConfig.COSMETIC_CATALOG[titleId or ""]
    if catalogItem then
        titleText = (catalogItem.Icon or "⭐") .. " " .. (catalogItem.Name or "Rookie")
    elseif titleId and titleId ~= "" then
        titleText = titleId:gsub("title_", ""):gsub("_", " "):upper()
    end

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Name = "TitleText"
    titleLbl.Size = UDim2.new(1, -8, 0, 18)
    titleLbl.Position = UDim2.new(0, 4, 0, 4)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text = titleText ~= "" and titleText or "🏏 CONTENDER"
    titleLbl.TextColor3 = borderCol
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextSize = 11
    titleLbl.Parent = frameBg

    -- Username Label
    local nameLbl = Instance.new("TextLabel")
    nameLbl.Name = "NameText"
    nameLbl.Size = UDim2.new(1, -8, 0, 20)
    nameLbl.Position = UDim2.new(0, 4, 0, 22)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text = player.DisplayName
    nameLbl.TextColor3 = WHITE
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 13
    nameLbl.Parent = frameBg
end

-- ─── 4. 3D Cricket Ball Builder (Match Equipment) ──────────────────────────
local function createBallModel(ballSkinId: string?): Model
    local ballSkin = ballSkinId or "ball_white"
    local ballModel = Instance.new("Model")
    ballModel.Name = "CricketBall"

    local isFlame  = ballSkin:find("flame") or ballSkin:find("fire")
    local isNebula = ballSkin:find("nebula") or ballSkin:find("cosmic")
    local isGold   = ballSkin:find("gold")
    local isPrism  = ballSkin:find("prism") or ballSkin:find("neon")
    local isWhite  = ballSkin:find("white")

    local ballColor = isFlame and Color3.fromRGB(255, 75, 20)
        or (isNebula and Color3.fromRGB(45, 15, 85)
        or (isGold and Color3.fromRGB(255, 215, 0)
        or (isPrism and Color3.fromRGB(200, 50, 255)
        or (isWhite and Color3.fromRGB(245, 245, 245)
        or Color3.fromRGB(180, 25, 25)))))

    local ballMat = (isFlame or isPrism) and Enum.Material.Neon
        or (isGold and Enum.Material.Metal
        or (isNebula and Enum.Material.ForceField
        or Enum.Material.SmoothPlastic))

    local ball = Instance.new("Part")
    ball.Name = "BallCore"
    ball.Shape = Enum.PartType.Ball
    ball.Size = Vector3.new(0.85, 0.85, 0.85)
    ball.Color = ballColor
    ball.Material = ballMat
    ball.CanCollide = false
    ball.Massless = true
    ball.Parent = ballModel
    ballModel.PrimaryPart = ball

    -- Raised cricket seam
    local seam = Instance.new("Part")
    seam.Name = "Seam"
    seam.Size = Vector3.new(0.88, 0.05, 0.88)
    seam.Color = (isWhite and Color3.fromRGB(180, 20, 20)) or Color3.fromRGB(255, 255, 255)
    seam.Material = Enum.Material.SmoothPlastic
    seam.CanCollide = false
    seam.Massless = true
    seam.CFrame = ball.CFrame * CFrame.Angles(math.rad(25), math.rad(45), 0)
    seam.Parent = ballModel

    local weldSeam = Instance.new("WeldConstraint")
    weldSeam.Part0 = ball; weldSeam.Part1 = seam; weldSeam.Parent = ball

    if isFlame then
        local fire = Instance.new("Fire")
        fire.Name = "BallFire"
        fire.Heat = 2.5
        fire.Size = 1.4
        fire.Color = Color3.fromRGB(255, 100, 20)
        fire.SecondaryColor = Color3.fromRGB(255, 220, 0)
        fire.Parent = ball

        local pl = Instance.new("PointLight")
        pl.Color = Color3.fromRGB(255, 120, 30)
        pl.Range = 4
        pl.Brightness = 0.2
        pl.Parent = ball
    elseif isNebula then
        local pl = Instance.new("PointLight")
        pl.Color = Color3.fromRGB(180, 50, 255)
        pl.Range = 5
        pl.Brightness = 0.2
        pl.Parent = ball

        local sparkles = Instance.new("Sparkles")
        sparkles.SparkleColor = Color3.fromRGB(200, 100, 255)
        sparkles.Parent = ball
    elseif isGold then
        local sparkles = Instance.new("Sparkles")
        sparkles.SparkleColor = Color3.fromRGB(255, 215, 0)
        sparkles.Parent = ball

        local pl = Instance.new("PointLight")
        pl.Color = Color3.fromRGB(255, 215, 0)
        pl.Range = 4
        pl.Brightness = 0.2
        pl.Parent = ball
    elseif isPrism then
        local pl = Instance.new("PointLight")
        pl.Color = Color3.fromRGB(0, 240, 255)
        pl.Range = 4
        pl.Brightness = 0.2
        pl.Parent = ball
    end

    return ballModel
end

-- ─── Public API ───────────────────────────────────────────────────────────────

--- Apply all equipped cosmetics to a player's character.
---@param player Player
---@param inMatch boolean? — if true, omits lobby back-bat so match batting logic handles it
function CosmeticApplierManager.applyCosmetics(player: Player, inMatch: boolean?)
    if not player or not player.Parent then return end
    local character = player.Character
    if not character or not character.Parent then return end

    local pm = _G.ProfileManager
    if not pm then return end
    local profile = pm.getProfile(player)
    if not profile then return end

    local equipped = profile.EquippedCosmetics or {}

    -- 1. Clear previous cosmetics
    clearOldCosmetics(character)

    -- 2. Apply LobbyEffect / Player Trail / Aura
    local lobbyEffectId = equipped["LobbyEffect"] or equipped["LobbyEffects"] or equipped["Aura"]
    if lobbyEffectId and lobbyEffectId ~= "" then
        applyLobbyEffect(character, lobbyEffectId)
    end

    -- 3. Apply Lobby Cricket Bat (if in lobby)
    if not inMatch then
        local batId = equipped["CricketBat"] or "bat_golden"
        applyLobbyBat(character, batId)
    end

    -- 4. Apply Overhead Title & Nameplate Frame
    local titleId = equipped["Title"] or profile.EquippedTitle
    local nameplateId = equipped["Nameplate"] or profile.EquippedNameplate
    applyTitleAndNameplate(character, titleId, nameplateId, player)
end

--- Generates a custom 3D bat model for CricketGameplayService during matches.
---@param batId string?
---@return Model
function CosmeticApplierManager.createMatchBat(batId: string?): Model
    return createBatModel(batId or "bat_golden")
end

--- Generates a custom 3D ball model for CricketGameplayService during matches.
---@param ballSkinId string?
---@return Model
function CosmeticApplierManager.createMatchBall(ballSkinId: string?): Model
    return createBallModel(ballSkinId or "ball_white")
end

-- ─── Player & Character Lifecycle Connections ─────────────────────────────────
local function onCharacterAdded(player: Player, character: Model)
    task.wait(0.5) -- wait for character limbs and profile to settle
    CosmeticApplierManager.applyCosmetics(player, false)
end

local function onPlayerAdded(player: Player)
    if player.Character then
        task.spawn(onCharacterAdded, player, player.Character)
    end
    player.CharacterAdded:Connect(function(char)
        onCharacterAdded(player, char)
    end)
end

for _, player in ipairs(Players:GetPlayers()) do
    task.spawn(onPlayerAdded, player)
end

Players.PlayerAdded:Connect(onPlayerAdded)

-- Register into _G
_G.CosmeticApplierManager = CosmeticApplierManager

print("[CosmeticApplierManager] Online. Full player aura, bat, trail, and title rendering active.")

return CosmeticApplierManager
