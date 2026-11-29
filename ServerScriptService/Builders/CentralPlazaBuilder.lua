--[[
    CentralPlazaBuilder.lua
    ══════════════════════════════════════════════════════════════════
    Builds the Central Plaza:
      • Circular marble plaza floor with inlaid gold pattern
      • Golden cricket ball fountain (spinning ball, water particles)
      • 8 ornate benches arranged around the fountain
      • 12 decorative palm/tree clusters
      • 4 ornate lampposts with PointLights
      • Pathways radiating outward to each area
      • Cricket-themed ground decals (pitch markings)
      • Fountain ambient sound placement

    The fountain ball spins server-side via a RunService heartbeat loop.

    Location in Studio: ServerScriptService > Builders > CentralPlazaBuilder
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local CentralPlazaBuilder = {}

-- ─── Helpers ──────────────────────────────────────────────────────────────────
local function part(parent, name, size, cf, color, material, transparency)
    local p        = Instance.new("Part")
    p.Name         = name
    p.Size         = size
    p.CFrame       = type(cf) == "userdata" and cf or CFrame.new(cf)
    p.Anchored     = true
    p.CanCollide   = true
    p.Color        = color or Color3.fromRGB(200, 200, 200)
    p.Material     = material or Enum.Material.SmoothPlastic
    p.Transparency = transparency or 0
    p.CastShadow   = true
    p.Parent       = parent
    return p
end

local function cylinder(parent, name, size, cf, color, material)
    local p     = part(parent, name, size, cf, color, material)
    local mesh  = Instance.new("CylinderMesh")
    mesh.Parent = p
    return p
end

local function sphere(parent, name, size, cf, color, material)
    local p     = part(parent, name, size, cf, color, material)
    local mesh  = Instance.new("SpecialMesh")
    mesh.MeshType = Enum.MeshType.Sphere
    mesh.Parent = p
    return p
end

local function addLight(p, brightness, range, color)
    local l = Instance.new("PointLight")
    l.Brightness = math.clamp((brightness or 2) * 0.08, 0.05, 0.22)
    l.Range = math.min(range or 18, 14)
    l.Color = color or Color3.fromRGB(255, 220, 150)
    l.Parent = p
    return l
end

local function makeTree(parent, position)
    -- Trunk
    local trunk = cylinder(parent, "TreeTrunk",
        Vector3.new(0.9, 8, 0.9),
        CFrame.new(position + Vector3.new(0, 4, 0)),
        Color3.fromRGB(120, 85, 45),
        Enum.Material.Wood
    )
    -- Canopy (three stacked spheres for volume)
    local offsets = {
        Vector3.new(0, 10, 0),
        Vector3.new(0.8, 9, 0.5),
        Vector3.new(-0.7, 9.5, -0.4),
    }
    local sizes = {5.5, 4, 3.5}
    for i, off in ipairs(offsets) do
        sphere(parent, "TreeCanopy" .. i,
            Vector3.new(sizes[i], sizes[i], sizes[i]),
            CFrame.new(position + off),
            Color3.fromRGB(45 + math.random(-10,10), 150 + math.random(-20,20), 45),
            Enum.Material.Grass
        )
    end
end

local function makeBench(parent, position, rotY)
    local cf = CFrame.new(position) * CFrame.Angles(0, math.rad(rotY), 0)
    -- Seat
    local seat = part(parent, "BenchSeat",
        Vector3.new(4, 0.3, 1.2),
        cf * CFrame.new(0, 0.75, 0),
        Color3.fromRGB(160, 110, 60),
        Enum.Material.Wood
    )
    -- Back
    local back = part(parent, "BenchBack",
        Vector3.new(4, 0.9, 0.2),
        cf * CFrame.new(0, 1.3, -0.55),
        Color3.fromRGB(160, 110, 60),
        Enum.Material.Wood
    )
    -- Legs
    for _, legOffset in ipairs({ Vector3.new(-1.6, 0, 0.4), Vector3.new(1.6, 0, 0.4),
                                  Vector3.new(-1.6, 0, -0.4), Vector3.new(1.6, 0, -0.4) }) do
        part(parent, "BenchLeg",
            Vector3.new(0.2, 0.75, 0.2),
            cf * CFrame.new(legOffset.X, 0.375, legOffset.Z),
            Color3.fromRGB(80, 60, 30),
            Enum.Material.Metal
        )
    end
end

local function makeLamppost(parent, position)
    -- Post
    cylinder(parent, "LampPost",
        Vector3.new(0.5, 14, 0.5),
        CFrame.new(position + Vector3.new(0, 7, 0)),
        Color3.fromRGB(60, 60, 70),
        Enum.Material.Metal
    )
    -- Arm
    part(parent, "LampArm",
        Vector3.new(0.3, 0.3, 2.5),
        CFrame.new(position + Vector3.new(0, 14, 1.2)),
        Color3.fromRGB(60, 60, 70),
        Enum.Material.Metal
    )
    -- Globe
    local globe = sphere(parent, "LampGlobe",
        Vector3.new(1.4, 1.4, 1.4),
        CFrame.new(position + Vector3.new(0, 14, 2.3)),
        Color3.fromRGB(255, 248, 225),
        Enum.Material.SmoothPlastic
    )
    addLight(globe, 1.5, 14, Color3.fromRGB(255, 235, 180))
end

-- ─── Build ────────────────────────────────────────────────────────────────────
function CentralPlazaBuilder.build(lobbyFolder: Folder, config: { [string]: any })
    local plazaFolder       = Instance.new("Folder")
    plazaFolder.Name        = "CentralPlaza"
    plazaFolder.Parent      = lobbyFolder

    local CX  = config.PLAZA_CENTER.X
    local CZ  = config.PLAZA_CENTER.Z
    local CY  = 0.5 -- Elevated raised platform level

    -- ── 1. Circular Raised Plaza Floor ────────────────────────────────────────
    -- Outer stone foundation base
    cylinder(plazaFolder, "PlazaSubBase",
        Vector3.new(66, 0.4, 66),
        CFrame.new(CX, 0.2, CZ),
        Color3.fromRGB(160, 155, 145),
        Enum.Material.Sandstone
    )

    -- Main polished marble plaza floor
    local plazaBase = cylinder(plazaFolder, "PlazaFloor",
        Vector3.new(62, 0.6, 62),
        CFrame.new(CX, CY, CZ),
        Color3.fromRGB(235, 230, 220),
        Enum.Material.Marble
    )

    -- Inner decorative gold inlay ring
    local goldRing = cylinder(plazaFolder, "PlazaGoldRing",
        Vector3.new(44, 0.08, 44),
        CFrame.new(CX, CY + 0.31, CZ),
        Color3.fromRGB(215, 185, 110),
        Enum.Material.Marble
    )
    goldRing.Transparency = 0.0

    -- ── 2. Beveled 4-Way Transition Step Ramps ──────────────────────────────
    -- North Ramp (towards Spawn)
    part(plazaFolder, "PlazaRampNorth",
        Vector3.new(16, 0.3, 6),
        CFrame.new(CX, 0.15, CZ + 32),
        Color3.fromRGB(210, 200, 185),
        Enum.Material.Sandstone
    )
    -- South Ramp (towards Practice Nets)
    part(plazaFolder, "PlazaRampSouth",
        Vector3.new(16, 0.3, 6),
        CFrame.new(CX, 0.15, CZ - 32),
        Color3.fromRGB(210, 200, 185),
        Enum.Material.Sandstone
    )
    -- East Ramp (towards Queue Arena)
    part(plazaFolder, "PlazaRampEast",
        Vector3.new(6, 0.3, 16),
        CFrame.new(CX + 32, 0.15, CZ),
        Color3.fromRGB(210, 200, 185),
        Enum.Material.Sandstone
    )
    -- West Ramp (towards Social Plaza)
    part(plazaFolder, "PlazaRampWest",
        Vector3.new(6, 0.3, 16),
        CFrame.new(CX - 32, 0.15, CZ),
        Color3.fromRGB(210, 200, 185),
        Enum.Material.Sandstone
    )

    -- ── Fountain Structure ───────────────────────────────────────────────────
    local FX, FY, FZ = config.FOUNTAIN_POSITION.X, config.FOUNTAIN_POSITION.Y, config.FOUNTAIN_POSITION.Z

    -- Pool basin (low wide cylinder)
    cylinder(plazaFolder, "FountainPool",
        Vector3.new(18, 1.2, 18),
        CFrame.new(FX, FY + 0.6, FZ),
        Color3.fromRGB(70, 120, 200),
        Enum.Material.SmoothPlastic
    )

    -- Pool rim
    cylinder(plazaFolder, "FountainRim",
        Vector3.new(20, 0.5, 20),
        CFrame.new(FX, FY + 1.0, FZ),
        Color3.fromRGB(230, 225, 210),
        Enum.Material.Marble
    )

    -- Center pillar
    cylinder(plazaFolder, "FountainPillar",
        Vector3.new(2, 6, 2),
        CFrame.new(FX, FY + 4, FZ),
        Color3.fromRGB(200, 190, 170),
        Enum.Material.Marble
    )

    -- Spinning golden cricket ball
    local ballSize = config.FOUNTAIN_BALL_SIZE
    local ball = sphere(plazaFolder, "FountainBall",
        Vector3.new(ballSize, ballSize, ballSize),
        CFrame.new(FX, FY + 8.5, FZ),
        Color3.fromRGB(255, 210, 0),
        Enum.Material.SmoothPlastic
    )
    ball.Anchored = true
    -- Ball glow
    addLight(ball, 1.5, 16, Color3.fromRGB(255, 210, 50))

    -- Seam lines on ball (two flat strips as decal approximation)
    for _, angle in ipairs({ 0, 90 }) do
        local seam = part(plazaFolder, "BallSeam",
            Vector3.new(0.15, ballSize * 0.9, 0.15),
            CFrame.new(FX, FY + 8.5, FZ) * CFrame.Angles(0, math.rad(angle), 0),
            Color3.fromRGB(200, 60, 60),
            Enum.Material.SmoothPlastic
        )
        seam.CastShadow = false
    end

    -- Water particle emitter
    local waterPart = cylinder(plazaFolder, "FountainWaterTop",
        Vector3.new(1, 0.5, 1),
        CFrame.new(FX, FY + 12, FZ),
        Color3.fromRGB(100, 180, 255),
        Enum.Material.SmoothPlastic
    )
    waterPart.Transparency = 0.5

    local particles = Instance.new("ParticleEmitter")
    particles.Texture         = "rbxassetid://6404953481"  -- water drop
    particles.Rate            = 40
    particles.SpreadAngle     = Vector2.new(25, 25)
    particles.Speed           = NumberRange.new(4, 8)
    particles.Lifetime        = NumberRange.new(1.2, 2.0)
    particles.Size            = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.3),
        NumberSequenceKeypoint.new(0.5, 0.5),
        NumberSequenceKeypoint.new(1, 0),
    })
    particles.Transparency    = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.7, 0.3),
        NumberSequenceKeypoint.new(1, 1),
    })
    particles.Color           = ColorSequence.new(Color3.fromRGB(120, 200, 255))
    particles.LightEmission   = 0.5
    particles.RotSpeed        = NumberRange.new(-45, 45)
    particles.Rotation        = NumberRange.new(0, 360)
    particles.Parent          = waterPart

    -- Fountain water sound
    local waterSound       = Instance.new("Sound")
    waterSound.SoundId     = "rbxassetid://1848354536"  -- verified water sound
    waterSound.Volume      = 0.22
    waterSound.Looped      = true
    waterSound.RollOffMaxDistance = 50
    waterSound.Parent      = waterPart
    waterSound:Play()

    -- Spinning animation (server heartbeat)
    local SPIN_SPEED = config.FOUNTAIN_SPIN_SPEED or 50   -- deg/s
    local ballBaseCF = CFrame.new(FX, FY + 8.5, FZ)
    RunService.Heartbeat:Connect(function(dt)
        if ball and ball.Parent then
            ballBaseCF = ballBaseCF * CFrame.Angles(0, math.rad(SPIN_SPEED * dt), math.rad(SPIN_SPEED * 0.3 * dt))
            ball.CFrame = ballBaseCF
        end
    end)

    -- ── Benches ──────────────────────────────────────────────────────────────
    for i = 1, 8 do
        local angle = (i - 1) / 8 * math.pi * 2
        local bPos  = Vector3.new(
            CX + math.cos(angle) * 24,
            CY + 0.5,
            CZ + math.sin(angle) * 24
        )
        local rotY  = math.deg(angle) + 90
        makeBench(plazaFolder, bPos, rotY)
    end

    -- ── Trees around plaza ───────────────────────────────────────────────────
    for i = 1, 12 do
        local angle = (i - 1) / 12 * math.pi * 2
        local dist  = 30 + (i % 3) * 3   -- vary distance slightly
        makeTree(plazaFolder,
            Vector3.new(CX + math.cos(angle) * dist, CY, CZ + math.sin(angle) * dist)
        )
    end

    -- ── Lampposts ────────────────────────────────────────────────────────────
    for i = 1, 4 do
        local angle = (i - 0.5) / 4 * math.pi * 2
        makeLamppost(plazaFolder,
            Vector3.new(CX + math.cos(angle) * 20, CY, CZ + math.sin(angle) * 20)
        )
    end

    -- (Note: Master pathways are built cleanly in DecorationBuilder to prevent overlapping)

    -- ── Cricket banner poles ─────────────────────────────────────────────────
    local BANNER_COLORS = {
        Color3.fromRGB(0, 80, 200),
        Color3.fromRGB(200, 50, 50),
        Color3.fromRGB(50, 170, 70),
        Color3.fromRGB(180, 150, 0),
    }
    local bannerPositions = {
        Vector3.new(CX - 32, CY, CZ - 15),
        Vector3.new(CX + 32, CY, CZ - 15),
        Vector3.new(CX - 32, CY, CZ + 15),
        Vector3.new(CX + 32, CY, CZ + 15),
    }
    for i, bpos in ipairs(bannerPositions) do
        -- Flag pole
        cylinder(plazaFolder, "BannerPole" .. i,
            Vector3.new(0.3, 12, 0.3),
            CFrame.new(bpos + Vector3.new(0, 6, 0)),
            Color3.fromRGB(180, 180, 190),
            Enum.Material.Metal
        )
        -- Flag
        local flag = part(plazaFolder, "BannerFlag" .. i,
            Vector3.new(4, 2.5, 0.1),
            CFrame.new(bpos + Vector3.new(2.2, 11, 0)),
            BANNER_COLORS[i],
            Enum.Material.SmoothPlastic
        )
        -- Neon trim on flag
        part(plazaFolder, "BannerTrim" .. i,
            Vector3.new(4, 0.2, 0.1),
            CFrame.new(bpos + Vector3.new(2.2, 9.9, 0)),
            Color3.fromRGB(255, 215, 0),
            Enum.Material.Neon
        )
    end

    print("[CentralPlazaBuilder] Built.")
end

return CentralPlazaBuilder
