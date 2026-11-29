--[[
    QueueAreaBuilder.lua
    ══════════════════════════════════════════════════════════════════
    Builds the Queue Area with three premium terminal stations:
      Ranked · Team 2v2 · Team 3v3
      (Casual removed in Phase 5)

    Each station includes:
      • Raised platform with themed colour
      • Booth structure with neon trim
      • LED sign displaying queue name (SurfaceGui)
      • Countdown display (placeholder)
      • Status display ("Waiting for players...")
      • Animated colour-cycling PointLight
      • Gate frame (two pillars + crossbar)
      • Neon ground markings

    CollectionService tags are applied to the terminal parts so the
    InteractionSystem can detect proximity.

    Location in Studio: ServerScriptService > Builders > QueueAreaBuilder
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local CollectionService = game:GetService("CollectionService")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")

local QueueAreaBuilder = {}

local function part(parent, name, size, cf, color, material, transparency)
    local p = Instance.new("Part")
    p.Name = name; p.Size = size
    p.CFrame = type(cf) == "userdata" and cf or CFrame.new(cf)
    p.Anchored = true; p.CanCollide = true
    p.Color = color or Color3.fromRGB(200,200,200)
    p.Material = material or Enum.Material.SmoothPlastic
    p.Transparency = transparency or 0
    p.Parent = parent
    return p
end

local function cylinder(parent, name, size, cf, color, material)
    local p = part(parent, name, size, cf, color, material)
    Instance.new("CylinderMesh").Parent = p
    return p
end

local function addLight(p, brightness, range, color)
    local l = Instance.new("PointLight")
    l.Brightness = math.clamp((brightness or 2) * 0.08, 0.05, 0.22)
    l.Range = math.min(range or 14, 14)
    l.Color = color
    l.Parent = p
    return l
end

local function addSG(p3d, face, title, subtitle, status, bgColor, accentColor)
    local sg = Instance.new("SurfaceGui")
    sg.Face = face or Enum.NormalId.Front
    sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    sg.PixelsPerStud = 50
    sg.Parent = p3d

    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1,0,1,0)
    bg.BackgroundColor3 = bgColor or Color3.fromRGB(10,15,40)
    bg.BorderSizePixel = 0
    bg.Parent = sg
    Instance.new("UICorner", bg).CornerRadius = UDim.new(0,8)

    local function lbl(text, size, pos, color, font, xAlign)
        local l = Instance.new("TextLabel")
        l.Size = size; l.Position = pos
        l.BackgroundTransparency = 1
        l.Text = text; l.TextColor3 = color or Color3.fromRGB(255,255,255)
        l.Font = font or Enum.Font.GothamBold
        l.TextScaled = true
        l.TextXAlignment = xAlign or Enum.TextXAlignment.Center
        l.Parent = bg; return l
    end

    lbl(title,   UDim2.new(1,0,0.3,0), UDim2.new(0,0,0.02,0), accentColor, Enum.Font.GothamBold)
    lbl(subtitle,UDim2.new(1,0,0.2,0), UDim2.new(0,0,0.32,0), Color3.fromRGB(200,200,200), Enum.Font.Gotham)
    lbl(status,  UDim2.new(0.9,0,0.18,0),UDim2.new(0.05,0,0.53,0), Color3.fromRGB(160,160,160), Enum.Font.Gotham)

    -- Countdown placeholder
    lbl("⏱  00:00", UDim2.new(1,0,0.22,0), UDim2.new(0,0,0.73,0), Color3.fromRGB(255,215,0), Enum.Font.GothamBold)

    return sg
end

local function buildStation(parent, stationCfg, idx)
    local POS = stationCfg.Position
    local COL = stationCfg.Color
    local GLO = stationCfg.GlowColor
    local NAM = stationCfg.Name
    local TAG = stationCfg.Tag

    -- ── Platform ─────────────────────────────────────────────────────────────
    local platform = part(parent, NAM .. "Platform",
        Vector3.new(14, 0.6, 12),
        CFrame.new(POS.X, POS.Y + 0.3, POS.Z),
        Color3.fromRGB(30, 40, 60),
        Enum.Material.SmoothPlastic
    )
    -- Accent edge on platform
    part(parent, NAM .. "PlatformRim",
        Vector3.new(14.4, 0.15, 12.4),
        CFrame.new(POS.X, POS.Y + 0.67, POS.Z),
        COL, Enum.Material.SmoothPlastic, 0.0
    )

    -- ── Booth Body ───────────────────────────────────────────────────────────
    local booth = part(parent, NAM .. "Booth",
        Vector3.new(10, 6, 4),
        CFrame.new(POS.X, POS.Y + 3.6, POS.Z - 3.5),
        Color3.fromRGB(20, 28, 55),
        Enum.Material.SmoothPlastic
    )
    -- Booth accent trim (left, right, top edges)
    for _, edgeCF in ipairs({
        CFrame.new(POS.X - 5.1, POS.Y + 3.6, POS.Z - 3.5),
        CFrame.new(POS.X + 5.1, POS.Y + 3.6, POS.Z - 3.5),
    }) do
        part(parent, NAM .. "BoothNeon",
            Vector3.new(0.25, 6.4, 4.4),
            edgeCF,
            COL, Enum.Material.SmoothPlastic, 0.0
        )
    end
    part(parent, NAM .. "BoothTopNeon",
        Vector3.new(10.5, 0.25, 4.4),
        CFrame.new(POS.X, POS.Y + 6.7, POS.Z - 3.5),
        COL, Enum.Material.SmoothPlastic, 0.0
    )

    -- ── LED Sign (SurfaceGui) ─────────────────────────────────────────────────
    local signFace = part(parent, NAM .. "Sign",
        Vector3.new(9, 5.5, 0.2),
        CFrame.new(POS.X, POS.Y + 3.6, POS.Z - 5.55),
        Color3.fromRGB(8, 12, 30),
        Enum.Material.SmoothPlastic
    )
    addSG(signFace, Enum.NormalId.Front,
        (NAM == "Ranked" and "🏆" or NAM == "Team2v2" and "🔥" or "⚡") .. "  " .. NAM:upper() .. "  QUEUE",
        (NAM == "Ranked" and "Solo · MMR-Based" or NAM == "Team2v2" and "2 vs 2 · Quick" or "3 vs 3 · Quick"),
        "Finding players...",
        Color3.fromRGB(8, 12, 30),
        COL
    )

    -- Sign glow
    addLight(signFace, 1, 10, COL)

    -- Tag the sign as interactive
    CollectionService:AddTag(signFace, TAG)

    -- ── Roof Overhang ─────────────────────────────────────────────────────────
    part(parent, NAM .. "Roof",
        Vector3.new(11, 0.5, 5),
        CFrame.new(POS.X, POS.Y + 7.1, POS.Z - 3.3),
        Color3.fromRGB(25, 35, 70),
        Enum.Material.SmoothPlastic
    )

    -- ── Gate Frame ───────────────────────────────────────────────────────────
    for _, xDir in ipairs({ -4.5, 4.5 }) do
        cylinder(parent, NAM .. "GatePillar",
            Vector3.new(0.8, 9, 0.8),
            CFrame.new(POS.X + xDir, POS.Y + 4.5, POS.Z + 3),
            Color3.fromRGB(50, 60, 80),
            Enum.Material.Metal
        )
        addLight(
            cylinder(parent, NAM .. "PillarTop",
                Vector3.new(1.4, 1.4, 1.4),
                CFrame.new(POS.X + xDir, POS.Y + 9.5, POS.Z + 3),
                GLO, Enum.Material.SmoothPlastic),
            1, 10, GLO
        )
    end
    -- Gate crossbar
    part(parent, NAM .. "GateBar",
        Vector3.new(9.5, 0.6, 0.6),
        CFrame.new(POS.X, POS.Y + 9.2, POS.Z + 3),
        COL, Enum.Material.SmoothPlastic, 0.0
    )

    -- ── Animated PointLight on booth ─────────────────────────────────────────
    local animLight = addLight(booth, 1.5, 12, COL)
    local phase     = idx * math.pi / 1.5    -- stagger between stations
    RunService.Heartbeat:Connect(function()
        if animLight and animLight.Parent then
            local t = os.clock()
            animLight.Brightness = 0.18 + math.sin(t * 2 + phase) * 0.06
        end
    end)

    -- ── Ground arrows pointing toward terminal ───────────────────────────────
    for i = 1, 3 do
        local arrow = part(parent, NAM .. "Arrow" .. i,
            Vector3.new(1.2, 0.12, 2),
            CFrame.new(POS.X, POS.Y + 0.67, POS.Z + 5 + i * 2.5),
            COL, Enum.Material.SmoothPlastic, 0.0
        )
    end
end

-- ─── Build Function ───────────────────────────────────────────────────────────
function QueueAreaBuilder.build(lobbyFolder: Folder, config: { [string]: any })
    local queueFolder = Instance.new("Folder")
    queueFolder.Name  = "QueueArea"
    queueFolder.Parent = lobbyFolder

    local CX = config.QUEUE_AREA_CENTER.X
    local CZ = config.QUEUE_AREA_CENTER.Z

    -- ── Elevated Queue Tournament Podium (Y = 0.8) ─────────────────────────
    -- Retaining base
    part(queueFolder, "QueueSubBase",
        Vector3.new(84, 0.4, 54),
        CFrame.new(CX, 0.2, CZ),
        Color3.fromRGB(160, 155, 145),
        Enum.Material.Sandstone
    )

    -- Main elevated arena pad
    part(queueFolder, "QueueGround",
        Vector3.new(80, 0.6, 50),
        CFrame.new(CX, 0.7, CZ),
        Color3.fromRGB(35, 45, 70),
        Enum.Material.SmoothPlastic
    )

    -- Entrance step ramp connecting to East Avenue walkway
    part(queueFolder, "QueueEntranceRamp",
        Vector3.new(12, 0.35, 20),
        CFrame.new(CX - 43, 0.2, CZ),
        Color3.fromRGB(210, 200, 185),
        Enum.Material.Sandstone
    )

    -- "QUEUE" heading sign
    local areaSign = part(queueFolder, "QueueAreaSign",
        Vector3.new(36, 4, 0.5),
        CFrame.new(CX, 13, CZ - 15),
        Color3.fromRGB(10, 15, 40),
        Enum.Material.SmoothPlastic
    )
    local sg = Instance.new("SurfaceGui")
    sg.Face = Enum.NormalId.Front
    sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    sg.PixelsPerStud = 50
    sg.Parent = areaSign

    local headerFr = Instance.new("Frame")
    headerFr.Size = UDim2.new(1,0,1,0)
    headerFr.BackgroundTransparency = 1
    headerFr.Parent = sg
    local hl = Instance.new("TextLabel", headerFr)
    hl.Size = UDim2.new(1,0,1,0)
    hl.BackgroundTransparency = 1
    hl.Text = "🏏  SELECT YOUR MATCH TYPE"
    hl.TextColor3 = Color3.fromRGB(255,215,0)
    hl.Font = Enum.Font.GothamBold
    hl.TextScaled = true
    addLight(areaSign, 1, 16, Color3.fromRGB(255,215,0))

    -- Build each station
    for i, stationCfg in ipairs(config.QUEUE_STATIONS) do
        buildStation(queueFolder, stationCfg, i)
    end

    -- Stadium lights along the queue area
    local lightPositions = {
        Vector3.new(CX - 35, 0, CZ - 20), Vector3.new(CX + 35, 0, CZ - 20),
        Vector3.new(CX - 35, 0, CZ + 20), Vector3.new(CX + 35, 0, CZ + 20),
    }
    for i, lp in ipairs(lightPositions) do
        cylinder(queueFolder, "StadiumLight" .. i,
            Vector3.new(0.6, 18, 0.6),
            CFrame.new(lp + Vector3.new(0, 9, 0)),
            Color3.fromRGB(60,60,70),
            Enum.Material.Metal
        )
        local head = part(queueFolder, "StadiumLightHead" .. i,
            Vector3.new(3, 1.5, 1.5),
            CFrame.new(lp + Vector3.new(0, 18.5, 0)),
            Color3.fromRGB(240,240,240),
            Enum.Material.SmoothPlastic
        )
        addLight(head, 2, 22, Color3.fromRGB(255, 245, 220))
    end

    print("[QueueAreaBuilder] Built.")
end

return QueueAreaBuilder
