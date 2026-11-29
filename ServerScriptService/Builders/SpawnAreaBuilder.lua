--[[
    SpawnAreaBuilder.lua
    ══════════════════════════════════════════════════════════════════
    Builds the Spawn Area:
      • Large cricket-green ground platform
      • Giant cricket-bat arch (two upright wedge pillars + bat head)
      • Illuminated "HAND CRICKET ARENA" welcome sign
      • 8 spawn plates arranged in a semi-circle
      • Decorative bunting / flags between arch pillars
      • Ground seam markings (cricket pitch lines)
      • Ambient PointLights

    All geometry uses primitive Roblox Parts / SpecialMeshes.
    No external assets required.

    Location in Studio: ServerScriptService > Builders > SpawnAreaBuilder
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local CollectionService = game:GetService("CollectionService")

local SpawnAreaBuilder = {}

-- ─── Helpers ──────────────────────────────────────────────────────────────────
local function part(parent, name, size, pos, color, material, transparency)
    local p           = Instance.new("Part")
    p.Name            = name
    p.Size            = size
    p.CFrame          = CFrame.new(pos)
    p.Anchored        = true
    p.CanCollide      = true
    p.Color           = color or Color3.fromRGB(163, 162, 165)
    p.Material        = material or Enum.Material.SmoothPlastic
    p.Transparency    = transparency or 0
    p.CastShadow      = true
    p.Parent          = parent
    return p
end

local function wedge(parent, name, size, cf, color, material)
    local p           = Instance.new("WedgePart")
    p.Name            = name
    p.Size            = size
    p.CFrame          = cf
    p.Anchored        = true
    p.CanCollide      = true
    p.Color           = color or Color3.fromRGB(220, 220, 220)
    p.Material        = material or Enum.Material.SmoothPlastic
    p.Parent          = parent
    return p
end

local function addLight(parent, brightness, range, color)
    local light           = Instance.new("PointLight")
    light.Brightness      = math.clamp((brightness or 2) * 0.08, 0.05, 0.22)
    light.Range           = math.min(range or 18, 14)
    light.Color           = color or Color3.fromRGB(255, 240, 200)
    light.Parent          = parent
    return light
end

local function addSurfaceGui(part3D, face, title, body, bgColor, textColor)
    local sg          = Instance.new("SurfaceGui")
    sg.Face           = face or Enum.NormalId.Front
    sg.SizingMode     = Enum.SurfaceGuiSizingMode.PixelsPerStud
    sg.PixelsPerStud  = 50
    sg.Parent         = part3D

    local frame       = Instance.new("Frame")
    frame.Size        = UDim2.new(1, 0, 1, 0)
    frame.BackgroundColor3 = bgColor or Color3.fromRGB(12, 20, 60)
    frame.BorderSizePixel  = 0
    frame.Parent      = sg

    local corner      = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent     = frame

    local titleLbl    = Instance.new("TextLabel")
    titleLbl.Size     = UDim2.new(1, 0, 0.45, 0)
    titleLbl.Position = UDim2.new(0, 0, 0.08, 0)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text     = title or ""
    titleLbl.TextColor3 = textColor or Color3.fromRGB(255, 215, 0)
    titleLbl.Font     = Enum.Font.GothamBold
    titleLbl.TextScaled = true
    titleLbl.Parent   = frame

    if body then
        local bodyLbl   = Instance.new("TextLabel")
        bodyLbl.Size    = UDim2.new(0.9, 0, 0.38, 0)
        bodyLbl.Position = UDim2.new(0.05, 0, 0.53, 0)
        bodyLbl.BackgroundTransparency = 1
        bodyLbl.Text    = body
        bodyLbl.TextColor3 = Color3.fromRGB(220, 220, 220)
        bodyLbl.Font    = Enum.Font.Gotham
        bodyLbl.TextScaled = true
        bodyLbl.TextWrapped = true
        bodyLbl.Parent  = frame
    end

    return sg
end

-- ─── Build Function ───────────────────────────────────────────────────────────
function SpawnAreaBuilder.build(lobbyFolder: Folder, config: { [string]: any })
    local spawnFolder        = Instance.new("Folder")
    spawnFolder.Name         = "SpawnArea"
    spawnFolder.Parent       = lobbyFolder

    local CENTER_X = 0
    local CENTER_Z = 55    -- in front of origin, players face -Z into lobby

    -- ── Paved Arrival Courtyard Platform (Elevated at Y = 0.7) ──────────────
    -- Outer stone retaining border (Top at Y = 0.4)
    part(spawnFolder, "SpawnBorder",
        Vector3.new(84, 0.5, 64),
        Vector3.new(CENTER_X, 0.15, CENTER_Z),
        Color3.fromRGB(150, 140, 125),
        Enum.Material.Sandstone
    )

    -- Main sandstone paved arrival court deck (Top at Y = 0.7)
    local ground = part(spawnFolder, "SpawnCourtyard",
        Vector3.new(80, 0.5, 60),
        Vector3.new(CENTER_X, 0.45, CENTER_Z),
        Color3.fromRGB(225, 215, 200),
        Enum.Material.Sandstone
    )

    -- Inlaid marble gold trim ring
    local inlay = part(spawnFolder, "SpawnInlayTrim",
        Vector3.new(64, 0.06, 44),
        Vector3.new(CENTER_X, 0.71, CENTER_Z),
        Color3.fromRGB(255, 215, 50),
        Enum.Material.Neon,
        0.5
    )

    -- Front transition ramp down to the main boulevard (Z: 21 to 25, Top at Y = 0.45)
    part(spawnFolder, "SpawnRampFront",
        Vector3.new(20, 0.35, 4),
        Vector3.new(CENTER_X, 0.22, CENTER_Z - 32),
        Color3.fromRGB(210, 200, 185),
        Enum.Material.Sandstone
    )

    -- Pitch lines (2 flat strips across the spawn platform)
    for _, xOffset in ipairs({ -8, 8 }) do
        local line = part(spawnFolder, "PitchLine",
            Vector3.new(0.3, 0.06, 40),
            Vector3.new(CENTER_X + xOffset, 0.72, CENTER_Z),
            Color3.fromRGB(240, 240, 240),
            Enum.Material.SmoothPlastic
        )
        line.CastShadow = false
    end

    -- ── Cricket Bat Arch ─────────────────────────────────────────────────────
    local ARCH_HEIGHT  = 18
    local ARCH_HALFGAP = 11   -- half-distance between the two pillars

    -- Left pillar (handle of bat)
    local leftHandle = part(spawnFolder, "ArchLeftHandle",
        Vector3.new(1.6, ARCH_HEIGHT, 1.6),
        Vector3.new(CENTER_X - ARCH_HALFGAP, ARCH_HEIGHT / 2, CENTER_Z + 15),
        Color3.fromRGB(180, 130, 70),
        Enum.Material.Wood
    )

    -- Right pillar
    local rightHandle = part(spawnFolder, "ArchRightHandle",
        Vector3.new(1.6, ARCH_HEIGHT, 1.6),
        Vector3.new(CENTER_X + ARCH_HALFGAP, ARCH_HEIGHT / 2, CENTER_Z + 15),
        Color3.fromRGB(180, 130, 70),
        Enum.Material.Wood
    )

    -- Bat blade (wide top section on each side)
    for _, xDir in ipairs({ -1, 1 }) do
        local blade = part(spawnFolder, "ArchBlade",
            Vector3.new(4.5, 8, 1.2),
            Vector3.new(CENTER_X + xDir * ARCH_HALFGAP, ARCH_HEIGHT + 4, CENTER_Z + 15),
            Color3.fromRGB(210, 160, 80),
            Enum.Material.Wood
        )
    end

    -- Cross-bar connecting the two pillars
    local crossBar = part(spawnFolder, "ArchCrossBar",
        Vector3.new(ARCH_HALFGAP * 2 - 2, 1.8, 1.6),
        Vector3.new(CENTER_X, ARCH_HEIGHT + 0.9, CENTER_Z + 15),
        Color3.fromRGB(255, 215, 0),
        Enum.Material.SmoothPlastic
    )
    addLight(crossBar, 1, 14, Color3.fromRGB(255, 220, 80))

    -- Gold accent balls on top of pillars
    for _, xDir in ipairs({ -1, 1 }) do
        local ball = part(spawnFolder, "ArchTopBall",
            Vector3.new(2.5, 2.5, 2.5),
            Vector3.new(CENTER_X + xDir * ARCH_HALFGAP, ARCH_HEIGHT + 8.5, CENTER_Z + 15),
            Color3.fromRGB(255, 215, 0),
            Enum.Material.SmoothPlastic
        )
        local mesh = Instance.new("SpecialMesh")
        mesh.MeshType = Enum.MeshType.Sphere
        mesh.Parent = ball
        addLight(ball, 1, 12, Color3.fromRGB(255, 210, 50))
    end

    -- ── Welcome Sign ─────────────────────────────────────────────────────────
    local signBacking = part(spawnFolder, "WelcomeSign",
        Vector3.new(22, 5, 0.5),
        Vector3.new(CENTER_X, ARCH_HEIGHT - 2, CENTER_Z + 14.6),
        Color3.fromRGB(10, 18, 50),
        Enum.Material.SmoothPlastic
    )
    addSurfaceGui(
        signBacking,
        Enum.NormalId.Front,
        "🏏  HAND CRICKET ARENA",
        "Become the Ultimate Champion",
        Color3.fromRGB(8, 15, 45),
        Color3.fromRGB(255, 215, 0)
    )
    addLight(signBacking, 1, 14, Color3.fromRGB(255, 220, 80))

    -- ── Spawn Plates ─────────────────────────────────────────────────────────
    local PLATE_POSITIONS = {
        Vector3.new(-24, 0.86, 45), Vector3.new(-12, 0.86, 45),
        Vector3.new(  0, 0.86, 45), Vector3.new( 12, 0.86, 45),
        Vector3.new( 24, 0.86, 45),
        Vector3.new(-18, 0.86, 55), Vector3.new(  0, 0.86, 55),
        Vector3.new( 18, 0.86, 55),
    }

    for i, pos in ipairs(PLATE_POSITIONS) do
        local plate = part(spawnFolder, "SpawnPlate" .. i,
            Vector3.new(3, 0.12, 3),
            pos,
            Color3.fromRGB(200, 205, 220),
            Enum.Material.SmoothPlastic
        )
        plate.Transparency = 0.2

        -- Tag the center one as the actual Roblox spawn
        if i == 3 then
            local sp = Instance.new("SpawnLocation")
            sp.Size     = Vector3.new(6, 0.5, 6)
            sp.CFrame   = CFrame.new(0, 1.1, 55)
            sp.Anchored = true
            sp.CanCollide = true
            sp.BrickColor = BrickColor.new("Medium stone grey")
            sp.Material   = Enum.Material.SmoothPlastic
            sp.Transparency = 0.8
            sp.Name       = "SpawnLocation"
            sp.Parent     = spawnFolder
        end
    end

    -- ── Decorative Bunting (string of flags) ─────────────────────────────────
    local FLAG_COLORS = {
        Color3.fromRGB(220, 50,  50),
        Color3.fromRGB(255, 200,  0),
        Color3.fromRGB(50, 180,  80),
        Color3.fromRGB(50, 100, 220),
        Color3.fromRGB(200,  50, 200),
    }
    for i = 1, 10 do
        local xPos   = CENTER_X - ARCH_HALFGAP + (ARCH_HALFGAP * 2 / 9) * (i - 1)
        local yPos   = ARCH_HEIGHT - 1 + math.sin((i - 1) / 9 * math.pi) * (-2)
        local flag   = part(spawnFolder, "BuntingFlag" .. i,
            Vector3.new(1.2, 0.8, 0.08),
            Vector3.new(xPos, yPos, CENTER_Z + 15),
            FLAG_COLORS[((i - 1) % #FLAG_COLORS) + 1],
            Enum.Material.SmoothPlastic
        )
        flag.CastShadow = false
    end

    -- ── Ambient ground lights along pathway ──────────────────────────────────
    for i = 1, 4 do
        local lPos = Vector3.new(CENTER_X - 32 + (i - 1) * 21, 0.5, CENTER_Z - 5)
        local lPart = part(spawnFolder, "GroundLight" .. i,
            Vector3.new(0.5, 0.5, 0.5),
            lPos,
            Color3.fromRGB(255, 200, 50),
            Enum.Material.SmoothPlastic
        )
        addLight(lPart, 1, 8, Color3.fromRGB(255, 210, 80))
    end

    print("[SpawnAreaBuilder] Built.")
end

return SpawnAreaBuilder
