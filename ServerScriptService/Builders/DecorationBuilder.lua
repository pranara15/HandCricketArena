--[[
    DecorationBuilder.lua
    ══════════════════════════════════════════════════════════════════
    Phase 1 & Phase 6.5.1: Master Pathway, Landscaping & Cricket Theme System.

    GLITCH-FREE ARCHITECTURE:
      • Non-overlapping, geometrically precise pathways (Top Surface = Y: 0.35)
      • Clean rectangular perimeter promenades with zero angled joint Z-fighting
      • Seamless connections to all 10 areas (Spawn, Plaza, Queues, Social, Practice, Shop, Spin, Gate)
      • Directional signposts, flowerbeds, trees, benches, and warm lampposts

    Location in Studio: ServerScriptService > Builders > DecorationBuilder
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local DecorationBuilder = {}

-- ─── Helper Functions ─────────────────────────────────────────────────────────
local function part(parent, name, size, cf, color, material, transparency)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = type(cf) == "userdata" and cf or CFrame.new(cf)
    p.Anchored = true
    p.CanCollide = true
    p.Color = color or Color3.fromRGB(200, 200, 200)
    p.Material = material or Enum.Material.SmoothPlastic
    p.Transparency = transparency or 0
    p.CastShadow = true
    p.Parent = parent
    return p
end

local function cylinder(parent, name, size, cf, color, material)
    local p = part(parent, name, size, cf, color, material)
    local mesh = Instance.new("CylinderMesh")
    mesh.Parent = p
    return p
end

local function sphere(parent, name, size, cf, color, material)
    local p = part(parent, name, size, cf, color, material)
    local m = Instance.new("SpecialMesh")
    m.MeshType = Enum.MeshType.Sphere
    m.Parent = p
    return p
end

local function addLight(p, b, r, c)
    local l = Instance.new("PointLight")
    l.Brightness = math.clamp((b or 2) * 0.08, 0.05, 0.25)
    l.Range = math.min(r or 18, 16)
    l.Color = c or Color3.fromRGB(255, 235, 180)
    l.Parent = p
    return l
end

-- ─── Landscaping Element Builders ─────────────────────────────────────────────

local function makeTree(parent, pos)
    cylinder(parent, "DecorTreeTrunk",
        Vector3.new(1.1, 10, 1.1),
        CFrame.new(pos + Vector3.new(0, 5, 0)),
        Color3.fromRGB(110, 75, 42),
        Enum.Material.Wood
    )
    local canopies = {
        { off = Vector3.new(0, 10.5, 0),       size = 6.2, col = Color3.fromRGB(42, 148, 42) },
        { off = Vector3.new(1.2, 12, 0.8),     size = 5.0, col = Color3.fromRGB(48, 160, 48) },
        { off = Vector3.new(-1.0, 11.5, -0.9), size = 4.8, col = Color3.fromRGB(38, 138, 38) },
        { off = Vector3.new(0, 14.2, 0),       size = 3.6, col = Color3.fromRGB(55, 172, 55) },
    }
    for i, c in ipairs(canopies) do
        sphere(parent, "DecorCanopy" .. i,
            Vector3.new(c.size, c.size, c.size),
            CFrame.new(pos + c.off),
            c.col,
            Enum.Material.Grass
        )
    end
end

local function makeLamp(parent, pos)
    cylinder(parent, "SLampPost",
        Vector3.new(0.5, 14, 0.5),
        CFrame.new(pos + Vector3.new(0, 7, 0)),
        Color3.fromRGB(55, 58, 68),
        Enum.Material.Metal
    )
    part(parent, "SLampArm",
        Vector3.new(0.3, 0.3, 2.0),
        CFrame.new(pos + Vector3.new(0, 14, 1.0)),
        Color3.fromRGB(55, 58, 68),
        Enum.Material.Metal
    )
    local g = sphere(parent, "SLampGlobe",
        Vector3.new(1.4, 1.4, 1.4),
        CFrame.new(pos + Vector3.new(0, 13.8, 1.8)),
        Color3.fromRGB(255, 248, 225),
        Enum.Material.SmoothPlastic
    )
    addLight(g, 1.5, 14, Color3.fromRGB(255, 235, 190))
end

local function makeBench(parent, pos, rotY)
    local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(rotY), 0)
    part(parent, "BenchSeat",
        Vector3.new(5.5, 0.35, 1.4),
        cf * CFrame.new(0, 0.8, 0),
        Color3.fromRGB(150, 105, 55),
        Enum.Material.Wood
    )
    part(parent, "BenchBack",
        Vector3.new(5.5, 1.2, 0.25),
        cf * CFrame.new(0, 1.5, -0.6),
        Color3.fromRGB(150, 105, 55),
        Enum.Material.Wood
    )
    for _, lx in ipairs({ -2.2, 2.2 }) do
        for _, lz in ipairs({ -0.5, 0.5 }) do
            part(parent, "BenchLeg",
                Vector3.new(0.25, 0.8, 0.25),
                cf * CFrame.new(lx, 0.4, lz),
                Color3.fromRGB(70, 50, 30),
                Enum.Material.Metal
            )
        end
    end
end

local function makeFlowerbed(parent, pos, size)
    part(parent, "PlanterBox",
        Vector3.new(size.X, 0.5, size.Z),
        CFrame.new(pos + Vector3.new(0, 0.25, 0)),
        Color3.fromRGB(170, 160, 145),
        Enum.Material.Sandstone
    )
    part(parent, "PlanterSoil",
        Vector3.new(size.X - 0.8, 0.1, size.Z - 0.8),
        CFrame.new(pos + Vector3.new(0, 0.55, 0)),
        Color3.fromRGB(75, 50, 30),
        Enum.Material.Slate
    )
    local flowerColors = {
        Color3.fromRGB(240, 50, 50),
        Color3.fromRGB(255, 215, 0),
        Color3.fromRGB(255, 255, 255),
        Color3.fromRGB(180, 80, 240),
        Color3.fromRGB(255, 120, 0),
    }
    local cols = math.max(1, math.floor(size.X / 2.5))
    local rows = math.max(1, math.floor(size.Z / 2.5))
    for r = 1, rows do
        for c = 1, cols do
            local fx = (c - (cols + 1) / 2) * 2.2
            local fz = (r - (rows + 1) / 2) * 2.2
            local col = flowerColors[((r + c) % #flowerColors) + 1]
            sphere(parent, "Flower",
                Vector3.new(0.9, 0.9, 0.9),
                CFrame.new(pos + Vector3.new(fx, 0.85, fz)),
                col,
                Enum.Material.Grass
            )
        end
    end
end

local function makeDirectionSign(parent, pos, directions: { { text: string, rotY: number, color: Color3? } })
    cylinder(parent, "SignPost",
        Vector3.new(0.6, 10, 0.6),
        CFrame.new(pos + Vector3.new(0, 5, 0)),
        Color3.fromRGB(110, 75, 42),
        Enum.Material.Wood
    )
    sphere(parent, "SignFinial",
        Vector3.new(1.2, 1.2, 1.2),
        CFrame.new(pos + Vector3.new(0, 10.4, 0)),
        Color3.fromRGB(255, 215, 0),
        Enum.Material.SmoothPlastic
    )
    for i, d in ipairs(directions) do
        local plankCF = CFrame.new(pos + Vector3.new(0, 9.2 - (i - 1) * 1.6, 0))
            * CFrame.Angles(0, math.rad(d.rotY), 0)
            * CFrame.new(3.0, 0, 0)

        local plank = part(parent, "SignPlank_" .. i,
            Vector3.new(6.0, 1.2, 0.25),
            plankCF,
            Color3.fromRGB(20, 25, 45),
            Enum.Material.SmoothPlastic
        )
        local sg = Instance.new("SurfaceGui")
        sg.Face = Enum.NormalId.Front
        sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        sg.PixelsPerStud = 50
        sg.Parent = plank

        local fr = Instance.new("Frame", sg)
        fr.Size = UDim2.new(1, 0, 1, 0)
        fr.BackgroundTransparency = 1

        local tl = Instance.new("TextLabel", fr)
        tl.Size = UDim2.new(1, -6, 1, 0)
        tl.Position = UDim2.new(0, 3, 0, 0)
        tl.BackgroundTransparency = 1
        tl.Text = d.text
        tl.TextColor3 = d.color or Color3.fromRGB(255, 215, 0)
        tl.Font = Enum.Font.GothamBold
        tl.TextScaled = true
        tl.TextXAlignment = Enum.TextXAlignment.Center
    end
end

local function makeScoreboard(parent, pos, rotY)
    cylinder(parent, "ScoreboardPole",
        Vector3.new(0.6, 10, 0.6),
        CFrame.new(pos + Vector3.new(0, 5, 0)),
        Color3.fromRGB(70, 70, 80),
        Enum.Material.Metal
    )
    local board = part(parent, "ScoreboardPanel",
        Vector3.new(12, 6, 0.5),
        CFrame.new(pos + Vector3.new(0, 13, 0)) * CFrame.Angles(0, math.rad(rotY), 0),
        Color3.fromRGB(5, 10, 25),
        Enum.Material.SmoothPlastic
    )
    addLight(board, 0.5, 12, Color3.fromRGB(100, 200, 255))

    local sg = Instance.new("SurfaceGui")
    sg.Face = Enum.NormalId.Front
    sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    sg.PixelsPerStud = 50
    sg.Parent = board

    local bg = Instance.new("Frame", sg)
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(5, 10, 25)
    bg.BorderSizePixel = 0

    local tl = Instance.new("TextLabel", bg)
    tl.Size = UDim2.new(1, 0, 1, 0)
    tl.BackgroundTransparency = 1
    tl.Text = "⭐  TOP CHAMPIONS\n🏏 Season 1 Arena"
    tl.TextColor3 = Color3.fromRGB(255, 215, 0)
    tl.Font = Enum.Font.GothamBold
    tl.TextScaled = true
end

-- ─── Main Build Function ──────────────────────────────────────────────────────
function DecorationBuilder.build(lobbyFolder: Folder, _config: { [string]: any })
    local decoFolder = Instance.new("Folder")
    decoFolder.Name = "Decorations"
    decoFolder.Parent = lobbyFolder

    local PATH_COLOR = Color3.fromRGB(215, 205, 190)
    local CURB_COLOR = Color3.fromRGB(160, 150, 135)
    local PATH_Y = 0.20 -- Sitting cleanly above grass (Y: 0.0 to 0.35)

    local function makeWalkway(name, size, cf)
        part(decoFolder, name, size, cf, PATH_COLOR, Enum.Material.Sandstone)
        local isHorizontal = size.X > size.Z
        if isHorizontal then
            part(decoFolder, name .. "_CurbN", Vector3.new(size.X, 0.35, 0.8), cf * CFrame.new(0, 0.05,  size.Z/2 + 0.4), CURB_COLOR, Enum.Material.Sandstone)
            part(decoFolder, name .. "_CurbS", Vector3.new(size.X, 0.35, 0.8), cf * CFrame.new(0, 0.05, -size.Z/2 - 0.4), CURB_COLOR, Enum.Material.Sandstone)
        else
            part(decoFolder, name .. "_CurbW", Vector3.new(0.8, 0.35, size.Z), cf * CFrame.new(-size.X/2 - 0.4, 0.05, 0), CURB_COLOR, Enum.Material.Sandstone)
            part(decoFolder, name .. "_CurbE", Vector3.new(0.8, 0.35, size.Z), cf * CFrame.new( size.X/2 + 0.4, 0.05, 0), CURB_COLOR, Enum.Material.Sandstone)
        end
    end

    -- ── 1. Clean Non-Overlapping Pathway Network ──────────────────────────────

    -- A. Spawn Boulevard: Central Plaza North Ramp (Z = 4) to Spawn Front Ramp (Z = 21)
    makeWalkway("Path_SpawnBoulevard", Vector3.new(14, 0.3, 17), CFrame.new(0, PATH_Y, 12.5))

    -- B. Tournament Way North: Central Plaza South Ramp (Z = -64) to Practice Entrance Ramp (Z = -88)
    makeWalkway("Path_TournamentWay_N", Vector3.new(14, 0.3, 24), CFrame.new(0, PATH_Y, -76))

    -- C. Tournament Way South: Practice South Edge (Z = -170) to Tournament Gate Ramp (Z = -187)
    makeWalkway("Path_TournamentWay_S", Vector3.new(14, 0.3, 17), CFrame.new(0, PATH_Y, -178.5))

    -- D. East Avenue 1: Central Plaza East Ramp (X = 34) to East Crossroads (X = 80) at Z = -30
    makeWalkway("Path_EastAvenue_1", Vector3.new(46, 0.3, 12), CFrame.new(57, PATH_Y, -30))

    -- E. East Avenue 2 (Turn down to Queue Arena Ramp): From Z = -30 to Z = -45 at X = 80
    makeWalkway("Path_EastAvenue_2", Vector3.new(12, 0.3, 16), CFrame.new(80, PATH_Y, -38))

    -- F. West Avenue 1: Central Plaza West Ramp (X = -34) to West Crossroads (X = -72) at Z = -30
    makeWalkway("Path_WestAvenue_1", Vector3.new(38, 0.3, 12), CFrame.new(-53, PATH_Y, -30))

    -- G. West Avenue 2 (Turn down to Social Plaza Ramp): From Z = -30 to Z = -45 at X = -72
    makeWalkway("Path_WestAvenue_2", Vector3.new(12, 0.3, 16), CFrame.new(-72, PATH_Y, -38))

    -- H. Cross-Campus Promenade West: Practice West Edge (X = -40) to Pro Shop Ramp (X = -75) at Z = -130
    makeWalkway("Path_Promenade_W", Vector3.new(35, 0.3, 12), CFrame.new(-57.5, PATH_Y, -130))

    -- I. Cross-Campus Promenade East: Practice East Edge (X = 40) to Lucky Spin Ramp (X = 70) at Z = -130
    makeWalkway("Path_Promenade_E", Vector3.new(30, 0.3, 12), CFrame.new(55, PATH_Y, -130))

    -- J. Queue to Lucky Spin Connector (X = 90, Z = -75 to -110)
    makeWalkway("Path_QueueToSpin", Vector3.new(10, 0.3, 35), CFrame.new(90, PATH_Y, -92.5))

    -- K. Social to Pro Shop Connector (X = -80, Z = -90 to -115)
    makeWalkway("Path_SocialToShop", Vector3.new(10, 0.3, 25), CFrame.new(-80, PATH_Y, -102.5))

    -- L. Clean Perimeter Park Promenades (Rectangular, zero angled joint flickering)
    makeWalkway("Perim_North", Vector3.new(240, 0.25, 8), CFrame.new(   0, PATH_Y, -265))
    makeWalkway("Perim_South", Vector3.new(240, 0.25, 8), CFrame.new(   0, PATH_Y,   75))
    makeWalkway("Perim_West",  Vector3.new(  8, 0.25, 332), CFrame.new(-125, PATH_Y,  -95))
    makeWalkway("Perim_East",  Vector3.new(  8, 0.25, 332), CFrame.new( 125, PATH_Y,  -95))

    -- ── 2. 3D Directional Signposts at Key Crossroads ─────────────────────────

    -- Plaza South Crossroad (0, -65)
    makeDirectionSign(decoFolder, Vector3.new(-12, 0, -65), {
        { text = "⬅️ 👥 Social Plaza & 🛒 Shop", rotY = -90, color = Color3.fromRGB(100, 220, 255) },
        { text = "➡️ 🏆 Ranked Queue & 🎡 Spin", rotY = 90, color = Color3.fromRGB(255, 200, 50) },
        { text = "⬆️ 🏏 Practice & 🏟️ Stadium", rotY = 180, color = Color3.fromRGB(100, 255, 120) },
        { text = "⬇️ 📍 Lobby Spawn", rotY = 0, color = Color3.fromRGB(255, 255, 255) },
    })

    -- Promenade Crossroads at Practice Entrance (0, -85)
    makeDirectionSign(decoFolder, Vector3.new(12, 0, -85), {
        { text = "⬅️ 🛒 Pro Shop Complex", rotY = -90, color = Color3.fromRGB(255, 180, 80) },
        { text = "➡️ 🎡 Lucky Spin Shrine", rotY = 90, color = Color3.fromRGB(220, 120, 255) },
        { text = "⬆️ 🎯 Practice Nets Lanes", rotY = 180, color = Color3.fromRGB(80, 255, 100) },
        { text = "⬇️ ⛲ Central Fountain Plaza", rotY = 0, color = Color3.fromRGB(255, 215, 0) },
    })

    -- ── 3. Street Lamps along All Main Walkways ───────────────────────────────
    local lampPositions = {
        -- Main Boulevard
        Vector3.new(-10, 0,  20), Vector3.new( 10, 0,  20),
        Vector3.new(-10, 0,   5), Vector3.new( 10, 0,   5),

        -- Tournament Way
        Vector3.new(-10, 0,  -70), Vector3.new( 10, 0,  -70),
        Vector3.new(-10, 0, -180), Vector3.new( 10, 0, -180),

        -- East & West Avenues
        Vector3.new( 55, 0, -38), Vector3.new(-51, 0, -38),

        -- Promenade
        Vector3.new(-55, 0, -122), Vector3.new( 55, 0, -122),
    }
    for _, lpos in ipairs(lampPositions) do
        makeLamp(decoFolder, lpos)
    end

    -- ── 4. Park Benches for Social Relaxation ─────────────────────────────────
    local benchSpots = {
        { pos = Vector3.new(-14, 0,  15), rotY = 90 },
        { pos = Vector3.new( 14, 0,  15), rotY = -90 },
        { pos = Vector3.new(-14, 0, -75), rotY = 90 },
        { pos = Vector3.new( 14, 0, -75), rotY = -90 },
        { pos = Vector3.new(-50, 0, -138), rotY = 0 },
        { pos = Vector3.new( 50, 0, -138), rotY = 0 },
    }
    for _, b in ipairs(benchSpots) do
        makeBench(decoFolder, b.pos, b.rotY)
    end

    -- ── 5. Vibrant Flowerbed Planters ─────────────────────────────────────────
    local flowerbeds = {
        { pos = Vector3.new(-15, 0,   8), size = Vector3.new(12, 1, 4) },
        { pos = Vector3.new( 15, 0,   8), size = Vector3.new(12, 1, 4) },
        { pos = Vector3.new(-15, 0, -55), size = Vector3.new(12, 1, 4) },
        { pos = Vector3.new( 15, 0, -55), size = Vector3.new(12, 1, 4) },
        { pos = Vector3.new(-45, 0, -22), size = Vector3.new(14, 1, 4) },
        { pos = Vector3.new( 45, 0, -22), size = Vector3.new(14, 1, 4) },
    }
    for _, fb in ipairs(flowerbeds) do
        makeFlowerbed(decoFolder, fb.pos, fb.size)
    end

    -- ── 6. Layered Trees Across the Campus ────────────────────────────────────
    local treePositions = {
        Vector3.new(-65,  0, -80),  Vector3.new( 65,  0, -80),
        Vector3.new(-65,  0, -150), Vector3.new( 65,  0, -150),
        Vector3.new(-105, 0, -50),  Vector3.new( 105, 0, -50),
        Vector3.new(-50,  0,  40),  Vector3.new( 50,  0,  40),
        Vector3.new(-105, 0, -10),  Vector3.new( 105, 0, -10),
        Vector3.new(-105, 0, -110), Vector3.new( 105, 0, -110),
        Vector3.new(-35,  0, -210), Vector3.new( 35,  0, -210),
        Vector3.new(-30,  0,   60), Vector3.new( 30,  0,   60),
    }
    for _, tpos in ipairs(treePositions) do
        makeTree(decoFolder, tpos)
    end

    -- ── 7. Cricket Sculptures & Themed Monuments ──────────────────────────────
    local MONUMENT_Z = -185
    cylinder(decoFolder, "StatueBase",
        Vector3.new(18, 1.2, 18),
        CFrame.new(0, 0.6, MONUMENT_Z),
        Color3.fromRGB(160, 155, 145),
        Enum.Material.Sandstone
    )
    cylinder(decoFolder, "StatueTier2",
        Vector3.new(14, 0.8, 14),
        CFrame.new(0, 1.6, MONUMENT_Z),
        Color3.fromRGB(230, 220, 200),
        Enum.Material.Marble
    )

    local monBall = sphere(decoFolder, "MonumentGoldenBall",
        Vector3.new(5.5, 5.5, 5.5),
        CFrame.new(0, 5.0, MONUMENT_Z),
        Color3.fromRGB(255, 205, 20),
        Enum.Material.SmoothPlastic
    )
    addLight(monBall, 1.5, 16, Color3.fromRGB(255, 215, 50))

    for _, xDir in ipairs({ -1, 1 }) do
        part(decoFolder, "MonumentBat_" .. xDir,
            Vector3.new(1.4, 14, 3.2),
            CFrame.new(xDir * 3.5, 7.5, MONUMENT_Z + 1.2) * CFrame.Angles(0, 0, math.rad(28 * xDir)),
            Color3.fromRGB(200, 150, 75),
            Enum.Material.Wood
        )
    end

    -- ── 8. Animated Scoreboard Screens ────────────────────────────────────────
    makeScoreboard(decoFolder, Vector3.new(-55, 0, -30), 0)
    makeScoreboard(decoFolder, Vector3.new( 55, 0, -30), 180)
    makeScoreboard(decoFolder, Vector3.new(-55, 0, -130), 0)
    makeScoreboard(decoFolder, Vector3.new( 55, 0, -130), 180)

    -- ── 9. Grand Tournament Approach Banners ──────────────────────────────────
    local BANNER_COLORS = {
        Color3.fromRGB(0, 85, 210),
        Color3.fromRGB(210, 45, 45),
        Color3.fromRGB(45, 175, 70),
        Color3.fromRGB(200, 160, 0),
    }
    for i = 1, 6 do
        for _, xDir in ipairs({ -1, 1 }) do
            local px = xDir * 14
            local pz = -140 + (i - 1) * (-16)
            cylinder(decoFolder, "ApproachBannerPole",
                Vector3.new(0.35, 16, 0.35),
                CFrame.new(px, 8, pz),
                Color3.fromRGB(180, 180, 190),
                Enum.Material.Metal
            )
            local col = BANNER_COLORS[((i - 1) % #BANNER_COLORS) + 1]
            local flag = part(decoFolder, "ApproachBannerFlag",
                Vector3.new(4.5, 3.2, 0.12),
                CFrame.new(px + (xDir * 2.5), 14, pz),
                col,
                Enum.Material.SmoothPlastic
            )
            part(decoFolder, "ApproachBannerTrim",
                Vector3.new(4.5, 0.25, 0.12),
                CFrame.new(px + (xDir * 2.5), 12.3, pz),
                Color3.fromRGB(255, 215, 0),
                Enum.Material.SmoothPlastic
            )
        end
    end

    print("[DecorationBuilder] Clean, non-overlapping pathway network & cricket landscaping constructed.")
end

return DecorationBuilder
