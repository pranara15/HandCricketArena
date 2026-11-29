--[[
    SocialAreaBuilder.lua
    ══════════════════════════════════════════════════════════════════
    Builds the Social Plaza — a warm gathering space west of the
    central fountain.

    Includes:
      • Decorated plaza floor with brick pattern
      • 8 benches arranged in social clusters
      • 4 round tables with umbrella
      • Potted plants / hanging flower spheres
      • 4 decorative lampposts
      • Ambient mood lighting
      • Collectionservice "Bench" tags on all benches

    Location in Studio: ServerScriptService > Builders > SocialAreaBuilder
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local CollectionService = game:GetService("CollectionService")

local SocialAreaBuilder = {}

local function part(parent, name, size, cf, color, material, transparency)
    local p = Instance.new("Part")
    p.Name = name; p.Size = size
    p.CFrame = type(cf)=="userdata" and cf or CFrame.new(cf)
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

local function sphere(parent, name, size, cf, color, material)
    local p = part(parent, name, size, cf, color, material)
    local m = Instance.new("SpecialMesh"); m.MeshType=Enum.MeshType.Sphere; m.Parent=p
    return p
end

local function addLight(p, b, r, c)
    local l=Instance.new("PointLight")
    l.Brightness=math.clamp((b or 2)*0.08, 0.05, 0.22)
    l.Range=math.min(r or 16, 14)
    l.Color=c or Color3.fromRGB(255, 235, 180)
    l.Parent=p
    return l
end

local function makeBench(parent, pos, rotY)
    local cf = CFrame.new(pos)*CFrame.Angles(0,math.rad(rotY),0)
    local seat = part(parent,"SocialBench",Vector3.new(4,0.3,1.2),cf*CFrame.new(0,0.75,0),
        Color3.fromRGB(155,105,55),Enum.Material.Wood)
    CollectionService:AddTag(seat, "Bench")

    part(parent,"SocialBenchBack",Vector3.new(4,0.9,0.2),cf*CFrame.new(0,1.3,-0.55),
        Color3.fromRGB(155,105,55),Enum.Material.Wood)
    for _,lx in ipairs({-1.6,1.6}) do for _,lz in ipairs({0.4,-0.4}) do
        part(parent,"SBLeg",Vector3.new(0.2,0.75,0.2),cf*CFrame.new(lx,0.375,lz),
            Color3.fromRGB(80,60,30),Enum.Material.Metal)
    end end
end

local function makeTable(parent, pos)
    -- Table top
    cylinder(parent,"SocialTableTop",Vector3.new(3.5,0.18,3.5),
        CFrame.new(pos+Vector3.new(0,1.05,0)),
        Color3.fromRGB(200,170,120),Enum.Material.Wood)
    -- Table leg
    cylinder(parent,"SocialTableLeg",Vector3.new(0.4,1.1,0.4),
        CFrame.new(pos+Vector3.new(0,0.55,0)),
        Color3.fromRGB(120,90,50),Enum.Material.Wood)
    -- Umbrella pole
    cylinder(parent,"UmbrellaPole",Vector3.new(0.15,3.5,0.15),
        CFrame.new(pos+Vector3.new(0,2.8,0)),
        Color3.fromRGB(200,50,50),Enum.Material.Metal)
    -- Umbrella canopy (flat sphere)
    local canopy = sphere(parent,"UmbrellaCanopy",Vector3.new(6,1.5,6),
        CFrame.new(pos+Vector3.new(0,4.5,0)),
        Color3.fromRGB(220,60,60),Enum.Material.SmoothPlastic)
    canopy.CastShadow=false
    -- Underside light
    addLight(canopy,0.5,8,Color3.fromRGB(255,180,180))
end

local function makePot(parent,pos)
    cylinder(parent,"Pot",Vector3.new(1.8,1.8,1.8),
        CFrame.new(pos+Vector3.new(0,0.9,0)),
        Color3.fromRGB(160,90,50),Enum.Material.SmoothPlastic)
    sphere(parent,"Plant",Vector3.new(2.8,2.8,2.8),
        CFrame.new(pos+Vector3.new(0,2.8,0)),
        Color3.fromRGB(40,160,50),Enum.Material.Grass)
end

local function makeLamppost(parent,pos)
    cylinder(parent,"SLamp",Vector3.new(0.4,12,0.4),
        CFrame.new(pos+Vector3.new(0,6,0)),
        Color3.fromRGB(70,70,80),Enum.Material.Metal)
    local g=sphere(parent,"SLampGlobe",Vector3.new(1.2,1.2,1.2),
        CFrame.new(pos+Vector3.new(0,12.8,0)),
        Color3.fromRGB(255,248,225),Enum.Material.SmoothPlastic)
    addLight(g,1.5,14,Color3.fromRGB(255,230,170))
end

function SocialAreaBuilder.build(lobbyFolder: Folder, config: { [string]: any })
    local socialFolder = Instance.new("Folder")
    socialFolder.Name  = "SocialArea"
    socialFolder.Parent = lobbyFolder

    local CX = config.SOCIAL_CENTER.X
    local CZ = config.SOCIAL_CENTER.Z

    -- ── Elevated Social Plaza Pavilion (Y = 0.6) ─────────────────────────
    -- Retaining base
    part(socialFolder, "SocialSubBase",
        Vector3.new(64, 0.4, 64),
        CFrame.new(CX, 0.2, CZ),
        Color3.fromRGB(160, 155, 145),
        Enum.Material.Sandstone
    )

    -- Main sandstone/brick plaza pad
    part(socialFolder, "SocialGround",
        Vector3.new(60, 0.6, 60),
        CFrame.new(CX, 0.5, CZ),
        Color3.fromRGB(195, 185, 165),
        Enum.Material.Sandstone
    )

    -- Border trim
    part(socialFolder, "SocialBorder",
        Vector3.new(61, 0.1, 61),
        CFrame.new(CX, 0.81, CZ),
        Color3.fromRGB(255, 205, 30),
        Enum.Material.Neon,
        0.5
    )

    -- Entrance step ramp connecting to West Avenue
    part(socialFolder, "SocialEntranceRamp",
        Vector3.new(10, 0.35, 18),
        CFrame.new(CX + 32, 0.2, CZ),
        Color3.fromRGB(210, 200, 185),
        Enum.Material.Sandstone
    )

    -- Gazebo roof in center
    cylinder(socialFolder, "GazeboRoof",
        Vector3.new(20, 1.5, 20),
        CFrame.new(CX, 8.5, CZ),
        Color3.fromRGB(180, 50, 50),
        Enum.Material.SmoothPlastic
    )
    -- Gazebo pillars
    for i=1,6 do
        local a=i/6*math.pi*2
        cylinder(socialFolder,"GazeboPillar"..i,
            Vector3.new(0.7,8,0.7),
            CFrame.new(CX+math.cos(a)*8,4,CZ+math.sin(a)*8),
            Color3.fromRGB(230,225,210),Enum.Material.Marble)
    end
    addLight(cylinder(socialFolder,"GazeboCenter",Vector3.new(1,0.5,1),
        CFrame.new(CX,8.5,CZ),Color3.fromRGB(255,230,180),Enum.Material.Neon),
        4,25,Color3.fromRGB(255,220,150))

    -- Tables (4 in gazebo area)
    makeTable(socialFolder,Vector3.new(CX-5,  0,CZ-5))
    makeTable(socialFolder,Vector3.new(CX+5,  0,CZ-5))
    makeTable(socialFolder,Vector3.new(CX-5,  0,CZ+5))
    makeTable(socialFolder,Vector3.new(CX+5,  0,CZ+5))

    -- Benches around perimeter
    local benchData={
        {Vector3.new(CX-22,0,CZ),  90},
        {Vector3.new(CX+22,0,CZ), -90},
        {Vector3.new(CX,  0,CZ-22),  0},
        {Vector3.new(CX,  0,CZ+22),180},
        {Vector3.new(CX-16,0,CZ-16), 45},
        {Vector3.new(CX+16,0,CZ-16),-45},
        {Vector3.new(CX-16,0,CZ+16),135},
        {Vector3.new(CX+16,0,CZ+16),-135},
    }
    for _,bd in ipairs(benchData) do makeBench(socialFolder,bd[1],bd[2]) end

    -- Potted plants
    for i=1,8 do
        local a=i/8*math.pi*2
        makePot(socialFolder,Vector3.new(CX+math.cos(a)*24,0,CZ+math.sin(a)*24))
    end

    -- Lampposts
    for i=1,4 do
        local a=(i-0.5)/4*math.pi*2
        makeLamppost(socialFolder,Vector3.new(CX+math.cos(a)*16,0,CZ+math.sin(a)*16))
    end

    -- Area sign
    local sign=part(socialFolder,"SocialSign",
        Vector3.new(16,3.5,0.4),
        CFrame.new(CX,8.5,CZ-32),
        Color3.fromRGB(10,18,50),Enum.Material.SmoothPlastic)
    addLight(sign,1.5,15,Color3.fromRGB(255,200,100))
    local sg=Instance.new("SurfaceGui"); sg.Face=Enum.NormalId.Front
    sg.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud=50; sg.Parent=sign
    local fr=Instance.new("Frame",sg); fr.Size=UDim2.new(1,0,1,0)
    fr.BackgroundTransparency=1
    local tl=Instance.new("TextLabel",fr); tl.Size=UDim2.new(1,0,1,0)
    tl.BackgroundTransparency=1; tl.Text="☕  SOCIAL PLAZA"
    tl.TextColor3=Color3.fromRGB(255,215,0); tl.Font=Enum.Font.GothamBold; tl.TextScaled=true

    print("[SocialAreaBuilder] Built.")
end

return SocialAreaBuilder
