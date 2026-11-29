--[[
    LuckySpinAreaBuilder.lua
    ══════════════════════════════════════════════════════════════════
    Builds the Lucky Spin Area (east-south of lobby):
      • Circular raised platform (SmoothPlastic & Sandstone)
      • Large horizontal turntable spin wheel (12 colored segments)
      • Smooth turntable rotation animation
      • Arrow pointer pointing at wheel
      • 4 decorative pillars with gentle ambient lighting
      • "LUCKY SPIN" interactive sign
      • CollectionService tag "LuckySpinArea"

    Location in Studio: ServerScriptService > Builders > LuckySpinAreaBuilder
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local CollectionService = game:GetService("CollectionService")
local RunService        = game:GetService("RunService")

local LuckySpinAreaBuilder = {}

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
    p.Parent = parent
    return p
end

local function cylinder(parent, name, size, cf, color, material, transparency)
    local p = part(parent, name, size, cf, color, material, transparency)
    local mesh = Instance.new("CylinderMesh")
    mesh.Parent = p
    return p
end

local function sphere(parent, name, size, cf, color, material, transparency)
    local p = part(parent, name, size, cf, color, material, transparency)
    local m = Instance.new("SpecialMesh")
    m.MeshType = Enum.MeshType.Sphere
    m.Parent = p
    return p
end

local function addLight(p, b, r, c)
    local l = Instance.new("PointLight")
    l.Brightness = math.clamp((b or 2) * 0.08, 0.05, 0.22)
    l.Range = math.min(r or 16, 14)
    l.Color = c or Color3.fromRGB(255, 220, 150)
    l.Parent = p
    return l
end

-- ─── Main Build Function ──────────────────────────────────────────────────────
function LuckySpinAreaBuilder.build(lobbyFolder: Folder, config: { [string]: any })
    local spinFolder = Instance.new("Folder")
    spinFolder.Name = "LuckySpinArea"
    spinFolder.Parent = lobbyFolder

    local CX = config.LUCKY_SPIN_CENTER.X
    local CZ = config.LUCKY_SPIN_CENTER.Z

    -- ── Elevated Golden Dais Platform (Y = 0.8) ───────────────────────────
    -- Retaining base
    cylinder(spinFolder, "SpinSubBase",
        Vector3.new(42, 0.4, 42),
        CFrame.new(CX, 0.2, CZ),
        Color3.fromRGB(160, 155, 145),
        Enum.Material.Sandstone
    )

    -- Main elevated platform
    cylinder(spinFolder, "SpinPlatform",
        Vector3.new(38, 0.6, 38),
        CFrame.new(CX, 0.6, CZ),
        Color3.fromRGB(30, 25, 60),
        Enum.Material.SmoothPlastic
    )

    -- Gold perimeter rim
    cylinder(spinFolder, "SpinPlatformRim",
        Vector3.new(38.6, 0.15, 38.6),
        CFrame.new(CX, 0.95, CZ),
        Color3.fromRGB(255, 215, 0),
        Enum.Material.SmoothPlastic,
        0.0
    )

    -- Entrance step ramp connecting to East Avenue / Promenade
    part(spinFolder, "SpinEntranceRamp",
        Vector3.new(14, 0.35, 12),
        CFrame.new(CX - 15, 0.2, CZ),
        Color3.fromRGB(210, 200, 185),
        Enum.Material.Sandstone
    )

    -- ── Horizontal Wheel Pedestal (Plinth) ────────────────────────────────────
    local plinth = cylinder(spinFolder, "WheelPlinth", Vector3.new(22, 1.2, 22),
        CFrame.new(CX, 1.2, CZ),
        Color3.fromRGB(20, 18, 45), Enum.Material.SmoothPlastic)
    cylinder(spinFolder, "PlinthGoldRim", Vector3.new(22.6, 0.15, 22.6),
        CFrame.new(CX, 1.85, CZ),
        Color3.fromRGB(255, 215, 0), Enum.Material.SmoothPlastic, 0.0)

    -- ── Horizontal Wheel Construction (Face pointing straight UP) ─────────────
    local WHEEL_Y = 2.0
    local WHEEL_DIAMETER = 20
    local NUM_SEGMENTS = 12

    local SEGMENT_COLORS = {
        Color3.fromRGB(230, 50, 50),   Color3.fromRGB(255, 140, 0),
        Color3.fromRGB(255, 215, 0),   Color3.fromRGB(80, 200, 80),
        Color3.fromRGB(0, 180, 220),   Color3.fromRGB(100, 80, 255),
        Color3.fromRGB(230, 50, 50),   Color3.fromRGB(255, 140, 0),
        Color3.fromRGB(255, 215, 0),   Color3.fromRGB(80, 200, 80),
        Color3.fromRGB(0, 180, 220),   Color3.fromRGB(100, 80, 255),
    }

    local SEGMENT_ICONS = { "🪙", "✨", "🎁", "🏏", "🪙", "⭐", "🎁", "✨", "🪙", "🔥", "🎁", "🏆" }
    local SEGMENT_REWARDS = { "100 C", "50 XP", "Bat Skin", "Crate", "250 C", "150 XP", "Trail", "75 XP", "500 C", "Flame", "Mythic", "Jackpot" }

    -- Circular Backing Plate
    local wheelBacking = cylinder(spinFolder, "WheelBacking", Vector3.new(WHEEL_DIAMETER, 0.6, WHEEL_DIAMETER),
        CFrame.new(CX, WHEEL_Y, CZ),
        Color3.fromRGB(15, 15, 35), Enum.Material.SmoothPlastic)

    -- Outer Gold Bezel Rim
    local outerRim = cylinder(spinFolder, "WheelOuterRim", Vector3.new(WHEEL_DIAMETER + 0.8, 0.7, WHEEL_DIAMETER + 0.8),
        CFrame.new(CX, WHEEL_Y, CZ),
        Color3.fromRGB(255, 215, 0), Enum.Material.SmoothPlastic, 0.0)
    outerRim.Parent = wheelBacking

    -- 12 Horizontal Wedge Segments
    local wheelParts = {}
    for i = 1, NUM_SEGMENTS do
        local angle = (i - 1) / NUM_SEGMENTS * math.pi * 2
        local col   = SEGMENT_COLORS[i] or Color3.fromRGB(255, 215, 0)
        local segRadius = WHEEL_DIAMETER * 0.28
        local px = CX + math.cos(angle) * segRadius
        local pz = CZ + math.sin(angle) * segRadius

        local seg = part(spinFolder, "WheelSeg_" .. i,
            Vector3.new(3.8, 0.2, 5.0),
            CFrame.new(px, WHEEL_Y + 0.35, pz) * CFrame.Angles(0, -angle + math.pi/2, 0),
            col, Enum.Material.SmoothPlastic
        )
        table.insert(wheelParts, seg)

        -- SurfaceGui on top of segment
        local sg = Instance.new("SurfaceGui")
        sg.Face = Enum.NormalId.Top
        sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        sg.PixelsPerStud = 40
        sg.Parent = seg

        local fr = Instance.new("Frame", sg)
        fr.Size = UDim2.new(1, 0, 1, 0)
        fr.BackgroundTransparency = 1

        local iconLbl = Instance.new("TextLabel", fr)
        iconLbl.Size = UDim2.new(1, 0, 0.5, 0)
        iconLbl.Position = UDim2.new(0, 0, 0.05, 0)
        iconLbl.BackgroundTransparency = 1
        iconLbl.Text = SEGMENT_ICONS[i] or "🎁"
        iconLbl.TextScaled = true

        local textLbl = Instance.new("TextLabel", fr)
        textLbl.Size = UDim2.new(1, 0, 0.45, 0)
        textLbl.Position = UDim2.new(0, 0, 0.5, 0)
        textLbl.BackgroundTransparency = 1
        textLbl.Text = SEGMENT_REWARDS[i] or "Prize"
        textLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        textLbl.Font = Enum.Font.GothamBold
        textLbl.TextScaled = true

        -- Gold divider peg between segments
        local pegAngle = angle + (math.pi / NUM_SEGMENTS)
        local pegX = CX + math.cos(pegAngle) * (WHEEL_DIAMETER * 0.46)
        local pegZ = CZ + math.sin(pegAngle) * (WHEEL_DIAMETER * 0.46)
        local peg = cylinder(spinFolder, "WheelPeg_" .. i,
            Vector3.new(0.6, 0.8, 0.6),
            CFrame.new(pegX, WHEEL_Y + 0.45, pegZ),
            Color3.fromRGB(255, 215, 0), Enum.Material.SmoothPlastic
        )
        table.insert(wheelParts, peg)
    end

    -- Wheel centre hub
    local hub = cylinder(spinFolder, "WheelHub", Vector3.new(4, 1.4, 4),
        CFrame.new(CX, WHEEL_Y + 0.9, CZ),
        Color3.fromRGB(255, 215, 0), Enum.Material.SmoothPlastic)
    addLight(hub, 1.5, 14, Color3.fromRGB(255, 215, 0))

    -- Tag hub as interactable
    CollectionService:AddTag(hub, "LuckySpinArea")

    -- ── Spin Animation (horizontal rotation) ──────────────────────────────────
    local wheelModel = Instance.new("Model")
    wheelModel.Name  = "SpinWheel"
    wheelModel.Parent = spinFolder

    wheelBacking.Parent = wheelModel
    hub.Parent          = wheelModel
    for _, seg in ipairs(wheelParts) do seg.Parent = wheelModel end

    local wheelRoot = cylinder(wheelModel, "WheelRoot", Vector3.new(0.1, 0.1, 0.1),
        CFrame.new(CX, WHEEL_Y + 0.45, CZ),
        Color3.fromRGB(0, 0, 0), Enum.Material.SmoothPlastic)
    wheelRoot.Transparency = 1
    wheelRoot.CanCollide   = false
    wheelModel.PrimaryPart = wheelRoot

    local SLOW_SPEED = 20
    RunService.Heartbeat:Connect(function(dt)
        if wheelModel and wheelModel.Parent and wheelRoot and wheelRoot.Parent then
            local newCF = wheelRoot.CFrame * CFrame.Angles(0, math.rad(SLOW_SPEED * dt), 0)
            wheelModel:SetPrimaryPartCFrame(newCF)
        end
    end)

    -- ── Arrow Pointer ─────────────────────────────────────────────────────────
    local arrow = part(spinFolder, "SpinArrow", Vector3.new(1.2, 0.5, 3.5),
        CFrame.new(CX, WHEEL_Y + 1.2, CZ + 10.5) * CFrame.Angles(0, math.pi, 0),
        Color3.fromRGB(255, 215, 0), Enum.Material.SmoothPlastic)
    local arrowTip = part(spinFolder, "SpinArrowTip", Vector3.new(2.2, 0.5, 1.8),
        CFrame.new(CX, WHEEL_Y + 1.2, CZ + 8.8) * CFrame.Angles(0, math.pi, 0),
        Color3.fromRGB(255, 60, 60), Enum.Material.SmoothPlastic)
    addLight(arrow, 1, 10, Color3.fromRGB(255, 215, 0))

    -- ── 4 Decorative Pillars ──────────────────────────────────────────────────
    for i = 1, 4 do
        local a = (i - 1) / 4 * math.pi * 2
        local ppos = Vector3.new(CX + math.cos(a) * 16, 0, CZ + math.sin(a) * 16)
        cylinder(spinFolder, "SpinPillar" .. i, Vector3.new(0.8, 14, 0.8),
            CFrame.new(ppos + Vector3.new(0, 7, 0)),
            Color3.fromRGB(80, 60, 120), Enum.Material.SmoothPlastic)

        local top = sphere(spinFolder, "SpinPillarTop" .. i, Vector3.new(2, 2, 2),
            CFrame.new(ppos + Vector3.new(0, 14.8, 0)),
            SEGMENT_COLORS[i * 3] or Color3.fromRGB(255, 215, 0), Enum.Material.SmoothPlastic)
        addLight(top, 1.5, 12, SEGMENT_COLORS[i * 3] or Color3.fromRGB(255, 215, 0))
    end

    -- ── Sign ──────────────────────────────────────────────────────────────────
    local sign = part(spinFolder, "LuckySpinSign", Vector3.new(18, 4, 0.5),
        CFrame.new(CX, 14, CZ - 14),
        Color3.fromRGB(20, 10, 50), Enum.Material.SmoothPlastic)
    addLight(sign, 1, 16, Color3.fromRGB(180, 60, 255))
    CollectionService:AddTag(sign, "LuckySpinArea")

    local sg = Instance.new("SurfaceGui")
    sg.Face = Enum.NormalId.Front
    sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    sg.PixelsPerStud = 50
    sg.Parent = sign

    local fr = Instance.new("Frame", sg)
    fr.Size = UDim2.new(1, 0, 1, 0)
    fr.BackgroundTransparency = 1

    local tl = Instance.new("TextLabel", fr)
    tl.Size = UDim2.new(1, 0, 1, 0)
    tl.BackgroundTransparency = 1
    tl.Text = "🎰  LUCKY SPIN"
    tl.TextColor3 = Color3.fromRGB(255, 215, 0)
    tl.Font = Enum.Font.GothamBold
    tl.TextScaled = true

    print("[LuckySpinAreaBuilder] Built.")
end

return LuckySpinAreaBuilder
