--[[
    StadiumBuilder.lua
    ══════════════════════════════════════════════════════════════════
    Builds a realistic, high-detail international cricket stadium.

    Features:
      • Non-glare architectural lighting (no blinding overexposure or neon bloom)
      • Multi-tiered grandstands with realistic colored seat sections
      • Structural steel roof canopy arches covering the seating tiers
      • Realistic 2-tone striped grass outfield & clay pitch
      • 3D Wooden Wickets & Stumps with bails at both pitch ends
      • 30-yard fielding circle line & boundary rope with sponsor boards
      • Dual sight screens at both ends of the pitch
      • 6 tall lattice steel floodlight towers with directed spot lighting
      • Grand stadium scoreboards & entrance arches

    Location in Studio: ServerScriptService > Builders > StadiumBuilder
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local RunService = game:GetService("RunService")

local StadiumBuilder = {}

-- ─── Helper Functions ─────────────────────────────────────────────────────────

local function part(parent, name, size, cf, color, material, transparency, canCollide)
    local p        = Instance.new("Part")
    p.Name         = name
    p.Size         = size
    p.CFrame       = typeof(cf) == "CFrame" and cf or CFrame.new(cf)
    p.Anchored     = true
    p.CanCollide   = canCollide == nil and true or canCollide
    p.Color        = color or Color3.fromRGB(180, 180, 190)
    p.Material     = material or Enum.Material.SmoothPlastic
    p.Transparency = transparency or 0
    p.CastShadow   = true
    p.Parent       = parent
    return p
end

local function cylinder(parent, name, size, cf, color, material)
    local p = part(parent, name, size, cf, color, material)
    local m = Instance.new("CylinderMesh")
    m.Parent = p
    return p
end

local function sphere(parent, name, size, cf, color)
    local p = part(parent, name, size, cf, color)
    local m = Instance.new("SpecialMesh")
    m.MeshType = Enum.MeshType.Sphere
    m.Parent   = p
    return p
end

local function addSpotLight(parent, brightness, range, angle, color)
    local light      = Instance.new("SpotLight")
    light.Brightness = math.clamp(brightness or 0.22, 0.05, 0.25)
    light.Range      = range or 80
    light.Angle      = angle or 55
    light.Color      = color or Color3.fromRGB(255, 245, 220)
    light.Face       = Enum.NormalId.Front
    light.Shadows    = true
    light.Parent     = parent
    return light
end

local function addSG(p3d, face, lines)
    local sg = Instance.new("SurfaceGui")
    sg.Face  = face or Enum.NormalId.Front
    sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    sg.PixelsPerStud = 40
    sg.Parent = p3d

    local bg = Instance.new("Frame", sg)
    bg.Size  = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(10, 15, 30)
    bg.BorderSizePixel  = 0

    local yOff = 0.02
    for _, line in ipairs(lines) do
        local h  = line.height or 0.22
        local tl = Instance.new("TextLabel", bg)
        tl.Size   = UDim2.new(1, -20, h, 0)
        tl.Position = UDim2.new(0, 10, yOff, 0)
        tl.BackgroundTransparency = 1
        tl.Text   = line.text or ""
        tl.TextColor3 = line.color or Color3.fromRGB(255, 255, 255)
        tl.Font   = line.bold and Enum.Font.GothamBold or Enum.Font.Gotham
        tl.TextScaled = true
        yOff = yOff + h + 0.02
    end
end

-- ─── Main Stadium Builder ─────────────────────────────────────────────────────

function StadiumBuilder.build(lobbyFolder: Folder, config: { [string]: any })
    local stadiumFolder = Instance.new("Folder")
    stadiumFolder.Name  = "Stadium"
    stadiumFolder.Parent = lobbyFolder

    -- Center of the Stadium Arena (Z = -310)
    local SX, SZ  = 0, -310
    local FIELD_R = 100
    local OUTER_R = 125

    -- ── 1. Outfield Grass (Striped Lawn Pattern) ──────────────────────────────
    -- Base Outfield disc
    cylinder(stadiumFolder, "OutfieldBase", Vector3.new(FIELD_R * 2, 0.4, FIELD_R * 2),
        CFrame.new(SX, 0.2, SZ), Color3.fromRGB(45, 110, 35), Enum.Material.Grass)

    -- Alternating two-tone grass rings for realistic lawn mowing pattern
    for r = 20, FIELD_R, 16 do
        local ringColor = (r / 16 % 2 == 0) and Color3.fromRGB(55, 125, 40) or Color3.fromRGB(40, 100, 30)
        cylinder(stadiumFolder, "GrassRing" .. r, Vector3.new(r * 2, 0.42, r * 2),
            CFrame.new(SX, 0.21, SZ), ringColor, Enum.Material.Grass)
    end

    -- ── 2. Inner Clay Pitch & Markings ────────────────────────────────────────
    -- Dirt / Clay Pitch
    local pitch = part(stadiumFolder, "Pitch", Vector3.new(12, 0.44, 64),
        CFrame.new(SX, 0.22, SZ), Color3.fromRGB(205, 185, 140), Enum.Material.SmoothPlastic)

    -- Pitch crease lines (white)
    local CREASE_Z_OFFSETS = { 20, -20 }  -- Batter crease at Z=-290, Bowler crease at Z=-330
    for _, zOff in ipairs(CREASE_Z_OFFSETS) do
        -- Popping crease line
        part(stadiumFolder, "PoppingCrease", Vector3.new(10, 0.46, 0.4),
            CFrame.new(SX, 0.23, SZ + zOff), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic)
        -- Return crease lines
        for _, xSide in ipairs({ -4.5, 4.5 }) do
            part(stadiumFolder, "ReturnCrease", Vector3.new(0.4, 0.46, 4),
                CFrame.new(SX + xSide, 0.23, SZ + zOff + (zOff > 0 and 2 or -2)),
                Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic)
        end
    end

    -- ── 3. 3D Wickets & Stumps ────────────────────────────────────────────────
    -- Build 3D stumps + bails at both ends (Z=-290 and Z=-330)
    for _, zStumps in ipairs({ 22, -22 }) do
        local stumpCenterZ = SZ + zStumps
        for _, xOff in ipairs({ -0.8, 0, 0.8 }) do
            -- Stump pole
            cylinder(stadiumFolder, "Stump", Vector3.new(0.25, 2.8, 0.25),
                CFrame.new(SX + xOff, 1.6, stumpCenterZ),
                Color3.fromRGB(220, 190, 130), Enum.Material.Wood)
        end
        -- Bails across top of stumps
        part(stadiumFolder, "Bail", Vector3.new(2.0, 0.15, 0.15),
            CFrame.new(SX, 3.05, stumpCenterZ),
            Color3.fromRGB(240, 210, 150), Enum.Material.Wood)
    end

    -- ── 4. 30-Yard Fielding Circle & Boundary Rope ────────────────────────────
    -- 30-Yard Inner Circle Line (white dashed parts)
    local INNER_CIRCLE_R = 45
    local N_DASHES = 36
    for i = 1, N_DASHES do
        local a = (i - 1) / N_DASHES * math.pi * 2
        local dx = math.cos(a) * INNER_CIRCLE_R
        local dz = math.sin(a) * INNER_CIRCLE_R
        part(stadiumFolder, "CircleDash" .. i, Vector3.new(3, 0.45, 0.3),
            CFrame.new(SX + dx, 0.22, SZ + dz) * CFrame.Angles(0, -a, 0),
            Color3.fromRGB(240, 240, 240), Enum.Material.SmoothPlastic, 0.3, false)
    end

    -- Boundary Rope (ring around outfield)
    local BOUNDARY_R = 92
    local N_ROPE    = 48
    for i = 1, N_ROPE do
        local a  = (i - 1) / N_ROPE * math.pi * 2
        local na = i / N_ROPE * math.pi * 2
        local mx = math.cos((a + na) / 2) * BOUNDARY_R
        local mz = math.sin((a + na) / 2) * BOUNDARY_R
        local len = BOUNDARY_R * math.pi * 2 / N_ROPE + 0.3
        cylinder(stadiumFolder, "BoundaryRope" .. i, Vector3.new(len, 0.8, 0.8),
            CFrame.new(SX + mx, 0.5, SZ + mz) * CFrame.Angles(0, math.atan2(mx, mz) + math.rad(90), 0),
            Color3.fromRGB(240, 240, 240), Enum.Material.Fabric)
    end

    -- Sponsor Ad Boards along boundary
    local SPONSORS = { "HAND CRICKET ARENA", "POWERPLAY 🏏", "SUPER SIXES ⚡", "SEASON 1 PRO" }
    local N_BOARDS = 24
    for i = 1, N_BOARDS do
        local a = (i - 1) / N_BOARDS * math.pi * 2
        local bx = math.cos(a) * (BOUNDARY_R + 3)
        local bz = math.sin(a) * (BOUNDARY_R + 3)
        local boardPart = part(stadiumFolder, "AdBoard" .. i, Vector3.new(8, 2.5, 0.6),
            CFrame.new(SX + bx, 1.5, SZ + bz) * CFrame.Angles(0, math.atan2(bx, bz) + math.rad(180), 0),
            Color3.fromRGB(20, 30, 50), Enum.Material.SmoothPlastic)
        addSG(boardPart, Enum.NormalId.Front, {
            { text = SPONSORS[(i % #SPONSORS) + 1], color = Color3.fromRGB(255, 215, 0), bold = true, height = 0.8 }
        })
    end

    -- ── 5. Sight Screens (Both ends behind pitch) ─────────────────────────────
    for _, zSight in ipairs({ 82, -82 }) do
        local screenFrame = part(stadiumFolder, "SightScreen", Vector3.new(24, 16, 1.2),
            CFrame.new(SX, 8, SZ + zSight), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic)
        part(stadiumFolder, "SightScreenBorder", Vector3.new(25, 17, 0.6),
            CFrame.new(SX, 8.5, SZ + zSight + (zSight > 0 and 0.4 or -0.4)),
            Color3.fromRGB(30, 40, 60), Enum.Material.Metal)
    end

    -- ── 6. Grandstand Facade & Multi-Tier Seating ─────────────────────────────
    -- Outer Stadium Facade Wall (Dark Slate Concrete & Steel Columns — NO glare)
    local WALL_H   = 28
    local N_PANELS = 36
    for i = 1, N_PANELS do
        local a  = (i - 1) / N_PANELS * math.pi * 2
        local na = i / N_PANELS * math.pi * 2
        local mx = math.cos((a + na) / 2) * OUTER_R
        local mz = math.sin((a + na) / 2) * OUTER_R
        local panelLen = OUTER_R * math.pi * 2 / N_PANELS + 0.4

        -- Main facade panel
        part(stadiumFolder, "OuterFacade" .. i, Vector3.new(panelLen, WALL_H, 3),
            CFrame.new(SX + mx, WALL_H / 2, SZ + mz) * CFrame.Angles(0, math.atan2(mx, mz) + math.rad(180), 0),
            Color3.fromRGB(35, 45, 60), Enum.Material.Concrete)

        -- Vertical architectural steel pillar between panels
        part(stadiumFolder, "Pillar" .. i, Vector3.new(2, WALL_H + 2, 4),
            CFrame.new(SX + math.cos(a) * (OUTER_R + 1.5), (WALL_H + 2) / 2, SZ + math.sin(a) * (OUTER_R + 1.5)),
            Color3.fromRGB(25, 30, 45), Enum.Material.Metal)
    end

    -- Seating Tier Colors (realistic stand sections: Red, Blue, Green, Gold)
    local SEAT_COLORS = {
        Color3.fromRGB(200, 40, 40),   -- Crimson Stand
        Color3.fromRGB(40, 120, 220),  -- Navy Stand
        Color3.fromRGB(40, 180, 80),   -- Emerald Stand
        Color3.fromRGB(240, 180, 40),  -- Gold Stand
    }

    local tiers = {
        { radius = 98,  width = 8, height = 5, y = 3,  color = Color3.fromRGB(170, 175, 185) },
        { radius = 106, width = 8, height = 6, y = 8,  color = Color3.fromRGB(150, 155, 165) },
        { radius = 114, width = 8, height = 7, y = 14, color = Color3.fromRGB(130, 135, 145) },
        { radius = 122, width = 8, height = 8, y = 20, color = Color3.fromRGB(110, 115, 125) },
    }

    for tierIdx, tier in ipairs(tiers) do
        local N_SEATS = 36
        for i = 1, N_SEATS do
            local a  = (i - 1) / N_SEATS * math.pi * 2
            local na = i / N_SEATS * math.pi * 2
            local midA = (a + na) / 2
            local deg  = math.deg(midA) % 360

            -- Leave South player tunnel & sight screen opening clear (65° to 115°)
            if deg >= 65 and deg <= 115 then continue end

            local mx = math.cos(midA) * tier.radius
            local mz = math.sin(midA) * tier.radius
            local segLen = tier.radius * math.pi * 2 / N_SEATS + 0.4

            -- Concrete tier step
            part(stadiumFolder, "TierStep" .. tierIdx .. "_" .. i,
                Vector3.new(segLen, tier.height, tier.width),
                CFrame.new(SX + mx, tier.y, SZ + mz) * CFrame.Angles(0, math.atan2(mx, mz) + math.rad(180), 0),
                tier.color, Enum.Material.Concrete)

            -- Colored seat row block on top of step
            local seatColor = SEAT_COLORS[(math.floor(i / 9) % #SEAT_COLORS) + 1]
            part(stadiumFolder, "SeatRow" .. tierIdx .. "_" .. i,
                Vector3.new(segLen - 0.2, 1.2, tier.width - 2),
                CFrame.new(SX + mx, tier.y + (tier.height / 2) + 0.6, SZ + mz) * CFrame.Angles(0, math.atan2(mx, mz) + math.rad(180), 0),
                seatColor, Enum.Material.SmoothPlastic, 0, false)
        end
    end

    -- ── 7. Stadium Steel Roof Canopy ──────────────────────────────────────────
    -- Curved cantilevered steel roof ring covering seating tiers
    local ROOF_R = 116
    local N_ROOF = 24
    for i = 1, N_ROOF do
        local a  = (i - 1) / N_ROOF * math.pi * 2
        local na = i / N_ROOF * math.pi * 2
        local midA = (a + na) / 2
        local deg  = math.deg(midA) % 360

        -- Keep roof opening above South entrance
        if deg >= 65 and deg <= 115 then continue end

        local mx = math.cos(midA) * ROOF_R
        local mz = math.sin(midA) * ROOF_R
        local segLen = ROOF_R * math.pi * 2 / N_ROOF + 0.6

        -- Canopy roof panel overhang
        part(stadiumFolder, "RoofCanopy" .. i, Vector3.new(segLen, 1.5, 24),
            CFrame.new(SX + mx, WALL_H + 4, SZ + mz) * CFrame.Angles(math.rad(-8), math.atan2(mx, mz) + math.rad(180), 0),
            Color3.fromRGB(30, 40, 60), Enum.Material.Metal)
    end

    -- ── 8. Real Lattice Steel Floodlight Towers (Non-Glare Lighting) ──────────
    local TOWER_R = 135
    local N_TOWERS = 6
    for i = 1, N_TOWERS do
        local a  = (i - 0.5) / N_TOWERS * math.pi * 2
        local px = SX + math.cos(a) * TOWER_R
        local pz = SZ + math.sin(a) * TOWER_R

        -- Steel lattice main mast
        cylinder(stadiumFolder, "FloodTower" .. i, Vector3.new(2.5, 50, 2.5),
            CFrame.new(px, 25, pz), Color3.fromRGB(50, 55, 70), Enum.Material.Metal)

        -- Cross-bracing gantry at top
        local gantryCF = CFrame.new(px - math.cos(a) * 6, 50, pz - math.sin(a) * 6) * CFrame.Angles(0, a, 0)
        local gantry = part(stadiumFolder, "FloodGantry" .. i, Vector3.new(12, 4, 3),
            gantryCF, Color3.fromRGB(60, 65, 80), Enum.Material.Metal)

        -- Light bulbs grid (soft warm white spotlights aimed down at pitch)
        local spotHead = part(stadiumFolder, "LightHead" .. i, Vector3.new(10, 3, 2),
            gantryCF * CFrame.new(0, -1, 1) * CFrame.Angles(math.rad(35), 0, 0),
            Color3.fromRGB(230, 230, 240), Enum.Material.SmoothPlastic)

        -- Gentle directed spotlight (NO blinding PointLight flare)
        addSpotLight(spotHead, 0.4, 90, 50, Color3.fromRGB(255, 248, 230))
    end

    -- ── 9. Giant Main Stadium Scoreboard ───────────────────────────────────────
    local sbW, sbH = 48, 18
    local sbPos    = Vector3.new(SX, WALL_H + 12, SZ - OUTER_R - 5)
    local sbFrame  = part(stadiumFolder, "ScoreboardFrame", Vector3.new(sbW + 4, sbH + 4, 3),
        CFrame.new(sbPos), Color3.fromRGB(20, 25, 40), Enum.Material.Metal)

    addSG(sbFrame, Enum.NormalId.Front, {
        { text = "🏏 HAND CRICKET ARENA", color = Color3.fromRGB(255, 215, 0), bold = true, height = 0.28 },
        { text = "INTERNATIONAL STADIUM", color = Color3.fromRGB(150, 180, 240), bold = false, height = 0.2 },
        { text = "LIVE MATCH SCREEN", color = Color3.fromRGB(255, 255, 255), bold = true, height = 0.3 },
        { text = "Season 1 • Practice & Ranked Arena", color = Color3.fromRGB(180, 180, 180), bold = false, height = 0.16 },
    })

    -- ── 10. Floating Golden Apex Sculpture ────────────────────────────────────
    local goldBall = sphere(stadiumFolder, "ApexGoldBall", Vector3.new(10, 10, 10),
        CFrame.new(SX, WALL_H + 28, SZ), Color3.fromRGB(255, 215, 0), Enum.Material.SmoothPlastic)

    -- Gentle continuous spin animation
    RunService.Heartbeat:Connect(function(dt)
        if goldBall and goldBall.Parent then
            goldBall.CFrame = goldBall.CFrame * CFrame.Angles(0, math.rad(10 * dt), 0)
        end
    end)

    -- ── 11. Animated 3D Spectator Audience in Grandstands ─────────────────────
    local audienceFolder = Instance.new("Folder")
    audienceFolder.Name  = "Audience"
    audienceFolder.Parent = stadiumFolder

    local SHIRT_PALETTE = {
        Color3.fromRGB(30, 120, 220),  -- Team Blue
        Color3.fromRGB(230, 180, 20),  -- Gold
        Color3.fromRGB(210, 40, 40),   -- Crimson
        Color3.fromRGB(40, 160, 70),   -- Green
        Color3.fromRGB(240, 240, 245), -- White Jersey
        Color3.fromRGB(150, 50, 210),  -- Purple
        Color3.fromRGB(255, 120, 30),  -- Orange
    }

    local SKIN_TONES = {
        Color3.fromRGB(230, 190, 150),
        Color3.fromRGB(200, 155, 110),
        Color3.fromRGB(170, 120, 80),
        Color3.fromRGB(130, 85, 55),
        Color3.fromRGB(245, 215, 180),
    }

    local animatedSpectators = {}

    for tierIdx, tier in ipairs(tiers) do
        local SPECTATORS_PER_TIER = 44 + (tierIdx * 6)
        local seatY = tier.y + (tier.height / 2) + 1.2

        for s = 1, SPECTATORS_PER_TIER do
            -- Occasional empty seat for realism
            if s % 7 == 0 then continue end

            local a = (s - 1) / SPECTATORS_PER_TIER * math.pi * 2
            local deg = math.deg(a) % 360

            -- Strictly exclude South opening (65° to 115°) so spectators are never in lobby or in front of cameras
            if deg >= 65 and deg <= 115 then continue end

            local specRadius = tier.radius - 1.2
            local px = SX + math.cos(a) * specRadius
            local pz = SZ + math.sin(a) * specRadius

            -- Angle facing directly toward the pitch center
            local lookAngle = math.atan2(SX - px, SZ - pz)
            local baseCF = CFrame.new(px, seatY, pz) * CFrame.Angles(0, lookAngle, 0)

            local shirtColor = SHIRT_PALETTE[math.random(1, #SHIRT_PALETTE)]
            local skinColor  = SKIN_TONES[math.random(1, #SKIN_TONES)]

            -- Spectator Model
            local specModel = Instance.new("Model")
            specModel.Name = "Spectator_" .. tierIdx .. "_" .. s
            specModel.Parent = audienceFolder

            -- Torso (Seated body - fully anchored)
            local torso = part(specModel, "Torso", Vector3.new(1.4, 1.5, 0.9),
                baseCF * CFrame.new(0, 0.75, 0), shirtColor, Enum.Material.Fabric, 0, false)

            -- Head (fully anchored)
            local head = sphere(specModel, "Head", Vector3.new(0.9, 0.9, 0.9),
                baseCF * CFrame.new(0, 1.85, 0), skinColor)
            head.CanCollide = false

            -- Cap / Hat (70% chance)
            if math.random(1, 10) <= 7 then
                local capColor = (math.random(1, 2) == 1) and shirtColor or Color3.fromRGB(30, 30, 40)
                part(specModel, "Cap", Vector3.new(0.95, 0.3, 1.2),
                    baseCF * CFrame.new(0, 2.2, 0.1), capColor, Enum.Material.SmoothPlastic, 0, false)
            end

            -- Arms
            local isCheering = (s % 3 == 0)
            local leftArmBase  = isCheering
                and baseCF * CFrame.new(-0.85, 1.4, 0.2) * CFrame.Angles(math.rad(130), math.rad(-15), 0)
                or baseCF * CFrame.new(-0.85, 0.65, 0.3) * CFrame.Angles(math.rad(30), 0, 0)
            local rightArmBase = isCheering
                and baseCF * CFrame.new(0.85, 1.4, 0.2) * CFrame.Angles(math.rad(130), math.rad(15), 0)
                or baseCF * CFrame.new(0.85, 0.65, 0.3) * CFrame.Angles(math.rad(30), 0, 0)

            local leftArm  = cylinder(specModel, "LeftArm", Vector3.new(0.35, 1.1, 0.35), leftArmBase, shirtColor, Enum.Material.Fabric)
            local rightArm = cylinder(specModel, "RightArm", Vector3.new(0.35, 1.1, 0.35), rightArmBase, shirtColor, Enum.Material.Fabric)
            leftArm.CanCollide = false
            rightArm.CanCollide = false

            -- Mini cheer sign / 6-Card (10% of audience)
            if s % 10 == 0 then
                local sign = part(specModel, "CheerCard", Vector3.new(1.8, 1.2, 0.08),
                    baseCF * CFrame.new(0, 1.9, 0.7) * CFrame.Angles(math.rad(20), 0, 0),
                    Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, 0, false)
                addSG(sign, Enum.NormalId.Front, {
                    { text = (s % 20 == 0) and "6 🏏" or "4 💥", color = Color3.fromRGB(220, 30, 30), bold = true, height = 0.85 }
                })
            end

            if isCheering then
                table.insert(animatedSpectators, {
                    LeftArm      = leftArm,
                    RightArm     = rightArm,
                    LeftArmBase  = leftArmBase,
                    RightArmBase = rightArmBase,
                    Phase        = math.random() * math.pi * 2,
                    Speed        = math.random(3, 6),
                })
            end
        end
    end

    -- Smooth Dancing & Arm-Waving animation for cheering spectators in stands
    local animTime = 0
    RunService.Heartbeat:Connect(function(dt)
        animTime = animTime + dt
        for _, spec in ipairs(animatedSpectators) do
            if spec.LeftArm and spec.LeftArm.Parent and spec.RightArm and spec.RightArm.Parent then
                local waveAngle = math.sin(animTime * spec.Speed + spec.Phase) * math.rad(22)
                spec.LeftArm.CFrame  = spec.LeftArmBase * CFrame.Angles(waveAngle, 0, waveAngle * 0.5)
                spec.RightArm.CFrame = spec.RightArmBase * CFrame.Angles(-waveAngle, 0, -waveAngle * 0.5)
            end
        end
    end)

    print(("[StadiumBuilder] Built realistic stadium with %d spectators in grandstands."):format(#audienceFolder:GetChildren()))
end

return StadiumBuilder
