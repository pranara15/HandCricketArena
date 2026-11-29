--[[
    BoundaryDomeBuilder.lua
    ══════════════════════════════════════════════════════════════════
    Constructs a monumental, futuristic sports arena boundary dome
    around the entire Hand Cricket Arena island campus AND Stadium.

    EXPANDED ARENA DOME GEOMETRY:
      • Center: (X = 0, Y = 0, Z = -175) — perfectly centered over both Stadium and Lobby.
      • Radius: RadiusX = 205, RadiusZ = 315, Height = 165.
      • 100% Solid Boundary & Collision Canopy covering the whole island from Z = -490 to Z = +140.
      • 24 glowing cyan & gold parabolic arch ribs spanning over the grandstands and lobby plazas.
      • 4 illuminated latitude rings at elevations Y=30, Y=75, Y=120, Y=155.
      • Apex Celestial Energy Core at (0, 165, -175) with rotating beacon beams.
      • 20 Perimeter Energy Boundary Posts with pulsing cyan/gold beacons.

    Location in Studio: ServerScriptService > Builders > BoundaryDomeBuilder
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local RunService = game:GetService("RunService")

local BoundaryDomeBuilder = {}

-- ─── Helper Functions ─────────────────────────────────────────────────────────
local function part(parent, name, size, cf, color, material, transparency, canCollide)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = type(cf) == "userdata" and cf or CFrame.new(cf)
    p.Anchored = true
    p.CanCollide = canCollide == nil and true or canCollide
    p.Color = color or Color3.fromRGB(0, 180, 255)
    p.Material = material or Enum.Material.SmoothPlastic
    p.Transparency = transparency or 0
    p.CastShadow = false
    p.Parent = parent
    return p
end

local function cylinder(parent, name, size, cf, color, material, transparency, canCollide)
    local p = part(parent, name, size, cf, color, material, transparency, canCollide)
    local mesh = Instance.new("CylinderMesh")
    mesh.Parent = p
    return p
end

local function sphere(parent, name, size, cf, color, material, transparency)
    local p = part(parent, name, size, cf, color, material, transparency, false)
    local m = Instance.new("SpecialMesh")
    m.MeshType = Enum.MeshType.Sphere
    m.Parent = p
    return p
end

local function addLight(p, b, r, c)
    local l = Instance.new("PointLight")
    l.Brightness = math.clamp((b or 1) * 0.08, 0.05, 0.25)
    l.Range = math.min(r or 25, 20)
    l.Color = c or Color3.fromRGB(100, 220, 255)
    l.Parent = p
    return l
end

-- ─── Main Build Function ──────────────────────────────────────────────────────
function BoundaryDomeBuilder.build(lobbyFolder: Folder, _config: { [string]: any })
    local domeFolder = Instance.new("Folder")
    domeFolder.Name = "BoundaryDome"
    domeFolder.Parent = lobbyFolder

    -- Center of the combined Stadium + Lobby Campus
    local CENTER_X = 0
    local CENTER_Y = 0
    local CENTER_Z = -175
    local RADIUS_X = 205
    local RADIUS_Z = 315
    local DOME_HEIGHT = 165

    -- ── 1. Impenetrable Collision Boundary (Walls + Ceiling) ──────────────────
    local wallThickness = 6
    local wallHeight = 175
    local walls = {
        { Name = "BoundaryWall_North", Size = Vector3.new(RADIUS_X * 2 + 30, wallHeight, wallThickness), Pos = Vector3.new(CENTER_X, wallHeight / 2, CENTER_Z - RADIUS_Z) },
        { Name = "BoundaryWall_South", Size = Vector3.new(RADIUS_X * 2 + 30, wallHeight, wallThickness), Pos = Vector3.new(CENTER_X, wallHeight / 2, CENTER_Z + RADIUS_Z) },
        { Name = "BoundaryWall_West",  Size = Vector3.new(wallThickness, wallHeight, RADIUS_Z * 2 + 30), Pos = Vector3.new(CENTER_X - RADIUS_X, wallHeight / 2, CENTER_Z) },
        { Name = "BoundaryWall_East",  Size = Vector3.new(wallThickness, wallHeight, RADIUS_Z * 2 + 30), Pos = Vector3.new(CENTER_X + RADIUS_X, wallHeight / 2, CENTER_Z) },
    }
    for _, w in ipairs(walls) do
        part(domeFolder, w.Name, w.Size, w.Pos, Color3.fromRGB(0, 180, 255), Enum.Material.ForceField, 0.95, true)
    end

    -- Top Sky Collision Ceiling (Covers full island up to Y = 175)
    part(domeFolder, "BoundaryCeiling",
        Vector3.new(RADIUS_X * 2 + 40, 6, RADIUS_Z * 2 + 40),
        Vector3.new(CENTER_X, DOME_HEIGHT + 10, CENTER_Z),
        Color3.fromRGB(0, 180, 255),
        Enum.Material.ForceField,
        1.0,
        true
    )

    -- ── 2. Geodesic Arena Canopy Ribs (Visual Arch Lattice) ───────────────────
    local NUM_RIBS = 24
    local SEGMENTS_PER_RIB = 10
    local RIB_COLOR = Color3.fromRGB(0, 210, 255)
    local ACCENT_GOLD = Color3.fromRGB(255, 215, 50)

    for i = 1, NUM_RIBS do
        local angle = (i - 1) / NUM_RIBS * math.pi * 2
        local isGold = (i % 4 == 1)
        local ribColor = isGold and ACCENT_GOLD or RIB_COLOR

        local prevPoint = Vector3.new(
            CENTER_X + math.cos(angle) * RADIUS_X,
            CENTER_Y,
            CENTER_Z + math.sin(angle) * RADIUS_Z
        )

        for s = 1, SEGMENTS_PER_RIB do
            local t = s / SEGMENTS_PER_RIB
            -- Parabolic arch formula
            local currentH = math.sin(t * math.pi * 0.5) * DOME_HEIGHT
            local currentR = math.cos(t * math.pi * 0.5)

            local currentPoint = Vector3.new(
                CENTER_X + math.cos(angle) * (RADIUS_X * currentR),
                CENTER_Y + currentH,
                CENTER_Z + math.sin(angle) * (RADIUS_Z * currentR)
            )

            local segDist = (currentPoint - prevPoint).Magnitude
            local segMid = (currentPoint + prevPoint) / 2
            local segCF = CFrame.new(segMid, currentPoint)

            part(domeFolder, "CanopyRib_" .. i .. "_" .. s,
                Vector3.new(0.7, 0.7, segDist),
                segCF,
                ribColor,
                Enum.Material.Neon,
                0.35,
                false
            )

            prevPoint = currentPoint
        end
    end

    -- ── 3. Horizontal Celestial Latitude Rings ───────────────────────────────
    local LATITUDE_LEVELS = {
        { h = 30,  alpha = 0.90, col = Color3.fromRGB(0, 160, 255) },
        { h = 75,  alpha = 0.75, col = Color3.fromRGB(0, 200, 255) },
        { h = 120, alpha = 0.55, col = Color3.fromRGB(255, 215, 80) },
        { h = 155, alpha = 0.30, col = Color3.fromRGB(180, 100, 255) },
    }

    local RING_SEGS = 36
    for _, lat in ipairs(LATITUDE_LEVELS) do
        local rx = RADIUS_X * math.cos(math.asin(lat.h / DOME_HEIGHT))
        local rz = RADIUS_Z * math.cos(math.asin(lat.h / DOME_HEIGHT))

        for j = 1, RING_SEGS do
            local a1 = (j - 1) / RING_SEGS * math.pi * 2
            local a2 = j / RING_SEGS * math.pi * 2
            local p1 = Vector3.new(CENTER_X + math.cos(a1) * rx, CENTER_Y + lat.h, CENTER_Z + math.sin(a1) * rz)
            local p2 = Vector3.new(CENTER_X + math.cos(a2) * rx, CENTER_Y + lat.h, CENTER_Z + math.sin(a2) * rz)

            local dist = (p2 - p1).Magnitude
            local mid = (p1 + p2) / 2
            local cf = CFrame.new(mid, p2)

            part(domeFolder, "LatitudeRing_" .. math.floor(lat.h) .. "_" .. j,
                Vector3.new(0.6, 0.6, dist),
                cf,
                lat.col,
                Enum.Material.Neon,
                0.4,
                false
            )
        end
    end

    -- ── 4. Apex Celestial Energy Core ────────────────────────────────────────
    local apexPos = Vector3.new(CENTER_X, CENTER_Y + DOME_HEIGHT, CENTER_Z)

    -- Apex ring hub
    cylinder(domeFolder, "ApexRingHub",
        Vector3.new(24, 2.5, 24),
        CFrame.new(apexPos),
        Color3.fromRGB(20, 35, 65),
        Enum.Material.SmoothPlastic,
        0,
        false
    )

    -- Apex energy orb
    local apexOrb = sphere(domeFolder, "ApexEnergyOrb",
        Vector3.new(14, 14, 14),
        CFrame.new(apexPos),
        Color3.fromRGB(0, 230, 255),
        Enum.Material.SmoothPlastic,
        0.15
    )
    local apexLight = addLight(apexOrb, 2, 22, Color3.fromRGB(0, 220, 255))

    -- Rotating beacon light beam
    local beaconArm = part(domeFolder, "ApexBeaconArm",
        Vector3.new(1.2, 1.2, 32),
        CFrame.new(apexPos + Vector3.new(0, 1.2, 0)),
        Color3.fromRGB(255, 215, 0),
        Enum.Material.SmoothPlastic,
        0.2,
        false
    )

    -- Pulse & spin animation
    local rotAngle = 0
    RunService.Heartbeat:Connect(function(dt)
        if beaconArm and beaconArm.Parent then
            rotAngle = (rotAngle + dt * 25) % 360
            beaconArm.CFrame = CFrame.new(apexPos + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, math.rad(rotAngle), 0)
        end
    end)

    -- ── 5. Perimeter Energy Boundary Beacons ──────────────────────────────────
    local NUM_BEACONS = 20
    for k = 1, NUM_BEACONS do
        local bAngle = (k - 1) / NUM_BEACONS * math.pi * 2
        local bx = CENTER_X + math.cos(bAngle) * (RADIUS_X - 4)
        local bz = CENTER_Z + math.sin(bAngle) * (RADIUS_Z - 4)

        -- Energy post
        cylinder(domeFolder, "BoundaryPost_" .. k,
            Vector3.new(2.0, 15, 2.0),
            CFrame.new(bx, 7.5, bz),
            Color3.fromRGB(40, 48, 65),
            Enum.Material.Metal
        )

        -- Glowing beacon top
        local bTop = sphere(domeFolder, "BoundaryBeacon_" .. k,
            Vector3.new(2.6, 2.6, 2.6),
            CFrame.new(bx, 15.5, bz),
            Color3.fromRGB(0, 210, 255),
            Enum.Material.SmoothPlastic,
            0.1
        )
        addLight(bTop, 1, 12, Color3.fromRGB(0, 200, 255))
    end

    print("[BoundaryDomeBuilder] Expanded boundary dome fully enclosing the stadium and lobby constructed.")
end

return BoundaryDomeBuilder
