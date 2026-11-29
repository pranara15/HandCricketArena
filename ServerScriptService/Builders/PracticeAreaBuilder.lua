--[[
    PracticeAreaBuilder.lua
    ══════════════════════════════════════════════════════════════════
    Builds the Practice Area (south of the central plaza):
      • 3 practice net lanes with frame structures
      • Walk-in archway entrance
      • Cricket pitch markings (crease lines)
      • Spectator bench beside nets
      • "Practice Nets" sign at entrance
      • Ambient PointLights on poles

    CollectionService tags "PracticeEntrance" on the archway.

    Location in Studio: ServerScriptService > Builders > PracticeAreaBuilder
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local CollectionService = game:GetService("CollectionService")

local PracticeAreaBuilder = {}

local function part(parent,name,size,cf,color,material,transparency)
    local p=Instance.new("Part")
    p.Name=name;p.Size=size
    p.CFrame=type(cf)=="userdata" and cf or CFrame.new(cf)
    p.Anchored=true;p.CanCollide=true
    p.Color=color or Color3.fromRGB(200,200,200)
    p.Material=material or Enum.Material.SmoothPlastic
    p.Transparency=transparency or 0
    p.Parent=parent;return p
end

local function cylinder(parent,name,size,cf,color,material)
    local p=part(parent,name,size,cf,color,material)
    Instance.new("CylinderMesh").Parent=p;return p
end

local function addLight(p,b,r,c)
    local l=Instance.new("PointLight")
    l.Brightness=math.clamp((b or 2)*0.08, 0.05, 0.22)
    l.Range=math.min(r or 16, 14)
    l.Color=c
    l.Parent=p
    return l
end

local function makeNetFrame(parent, originX, originZ)
    -- 4 vertical poles
    local poles = {
        {originX-6, originZ},
        {originX+6, originZ},
        {originX-6, originZ-24},
        {originX+6, originZ-24},
    }
    local HEIGHT = 14
    for i,p in ipairs(poles) do
        cylinder(parent,"NetPole"..i,
            Vector3.new(0.5,HEIGHT,0.5),
            CFrame.new(p[1],HEIGHT/2,p[2]),
            Color3.fromRGB(180,180,190),Enum.Material.Metal)
    end
    -- Top horizontal bars
    part(parent,"NetTopBar1",Vector3.new(12.5,0.4,0.4),
        CFrame.new(originX,HEIGHT+0.2,originZ),
        Color3.fromRGB(180,180,190),Enum.Material.Metal)
    part(parent,"NetTopBar2",Vector3.new(12.5,0.4,0.4),
        CFrame.new(originX,HEIGHT+0.2,originZ-24),
        Color3.fromRGB(180,180,190),Enum.Material.Metal)
    part(parent,"NetSideBar1",Vector3.new(0.4,0.4,24.5),
        CFrame.new(originX-6,HEIGHT+0.2,originZ-12),
        Color3.fromRGB(180,180,190),Enum.Material.Metal)
    part(parent,"NetSideBar2",Vector3.new(0.4,0.4,24.5),
        CFrame.new(originX+6,HEIGHT+0.2,originZ-12),
        Color3.fromRGB(180,180,190),Enum.Material.Metal)
    -- Net panels (semi-transparent thin parts)
    part(parent,"NetBack",Vector3.new(12,HEIGHT,0.15),
        CFrame.new(originX,HEIGHT/2,originZ-24),
        Color3.fromRGB(220,220,220),Enum.Material.Fabric,0.5)
    part(parent,"NetLeft",Vector3.new(0.15,HEIGHT,24),
        CFrame.new(originX-6,HEIGHT/2,originZ-12),
        Color3.fromRGB(220,220,220),Enum.Material.Fabric,0.5)
    part(parent,"NetRight",Vector3.new(0.15,HEIGHT,24),
        CFrame.new(originX+6,HEIGHT/2,originZ-12),
        Color3.fromRGB(220,220,220),Enum.Material.Fabric,0.5)
    -- Floor inside net
    part(parent,"NetFloor",Vector3.new(12,0.3,24),
        CFrame.new(originX,0.15,originZ-12),
        Color3.fromRGB(230,215,170),Enum.Material.SmoothPlastic)
    -- Crease lines
    part(parent,"Crease1",Vector3.new(10,0.05,0.2),
        CFrame.new(originX,0.31,originZ-6),
        Color3.fromRGB(255,255,255),Enum.Material.SmoothPlastic)
    part(parent,"Crease2",Vector3.new(10,0.05,0.2),
        CFrame.new(originX,0.31,originZ-18),
        Color3.fromRGB(255,255,255),Enum.Material.SmoothPlastic)
    -- Centre pitch strip
    part(parent,"PitchStrip",Vector3.new(2.5,0.04,24),
        CFrame.new(originX,0.32,originZ-12),
        Color3.fromRGB(200,185,140),Enum.Material.Grass)
    -- Light above net
    local lp=cylinder(parent,"NetLight",Vector3.new(0.4,0.4,0.4),
        CFrame.new(originX,HEIGHT+0.8,originZ-12),
        Color3.fromRGB(255,248,225),Enum.Material.SmoothPlastic)
    addLight(lp,1.5,14,Color3.fromRGB(255,235,190))
end

function PracticeAreaBuilder.build(lobbyFolder: Folder, config: { [string]: any })
    local practiceFolder = Instance.new("Folder")
    practiceFolder.Name  = "PracticeArea"
    practiceFolder.Parent = lobbyFolder

    local CX = config.PRACTICE_CENTER.X
    local CZ = config.PRACTICE_CENTER.Z

    -- ── Elevated Practice Arena Court (Y = 0.7) ───────────────────────────
    -- Retaining base (Top at Y = 0.4)
    part(practiceFolder, "PracticeSubBase",
        Vector3.new(84, 0.5, 84),
        CFrame.new(CX, 0.15, CZ),
        Color3.fromRGB(150, 140, 125),
        Enum.Material.Sandstone
    )

    -- Main professional astroturf bowling court (Top at Y = 0.7)
    part(practiceFolder, "PracticeGround",
        Vector3.new(80, 0.5, 80),
        CFrame.new(CX, 0.45, CZ),
        Color3.fromRGB(28, 85, 35),
        Enum.Material.Fabric
    )

    -- White bowling crease boundary line
    for _, laneX in ipairs({ CX - 20, CX, CX + 20 }) do
        -- Bowling crease
        local crease = part(practiceFolder, "BowlingCrease",
            Vector3.new(10, 0.05, 0.4),
            CFrame.new(laneX, 0.72, CZ - 20),
            Color3.fromRGB(240, 240, 240),
            Enum.Material.SmoothPlastic
        )
        crease.CastShadow = false

        -- Batting crease
        local bCrease = part(practiceFolder, "BattingCrease",
            Vector3.new(10, 0.05, 0.4),
            CFrame.new(laneX, 0.72, CZ + 5),
            Color3.fromRGB(240, 240, 240),
            Enum.Material.SmoothPlastic
        )
        bCrease.CastShadow = false
    end

    -- Entrance step ramp connecting to Tournament Way
    part(practiceFolder, "PracticeEntranceRamp",
        Vector3.new(18, 0.35, 4),
        CFrame.new(CX, 0.22, CZ + 42),
        Color3.fromRGB(210, 200, 185),
        Enum.Material.Sandstone
    )

    -- 3 Net Lanes (side by side)
    makeNetFrame(practiceFolder, CX-20, CZ-10)
    makeNetFrame(practiceFolder, CX,    CZ-10)
    makeNetFrame(practiceFolder, CX+20, CZ-10)

    -- ── Entrance Arch ─────────────────────────────────────────────────────────
    local ARCH_H = 10
    -- Left pillar
    local leftPillar = cylinder(practiceFolder,"EntranceLeft",
        Vector3.new(1.2,ARCH_H,1.2),
        CFrame.new(CX-8,ARCH_H/2,CZ+28),
        Color3.fromRGB(200,190,170),Enum.Material.Marble)
    -- Right pillar
    local rightPillar = cylinder(practiceFolder,"EntranceRight",
        Vector3.new(1.2,ARCH_H,1.2),
        CFrame.new(CX+8,ARCH_H/2,CZ+28),
        Color3.fromRGB(200,190,170),Enum.Material.Marble)
    -- Arch crossbar
    local crossBar = part(practiceFolder,"EntranceBar",
        Vector3.new(17,1,1.2),
        CFrame.new(CX,ARCH_H+0.5,CZ+28),
        Color3.fromRGB(255,200,30),Enum.Material.SmoothPlastic)
    addLight(crossBar,1,14,Color3.fromRGB(255,210,50))

    -- Entrance sign
    local sign=part(practiceFolder,"PracticeSign",
        Vector3.new(14,3,0.4),
        CFrame.new(CX,ARCH_H+2.5,CZ+27.8),
        Color3.fromRGB(10,30,10),Enum.Material.SmoothPlastic)
    addLight(sign,1.5,12,Color3.fromRGB(80,255,80))
    -- Tag for interaction
    CollectionService:AddTag(sign,"PracticeEntrance")
    CollectionService:AddTag(crossBar,"PracticeEntrance")

    local sg=Instance.new("SurfaceGui"); sg.Face=Enum.NormalId.Front
    sg.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud=50; sg.Parent=sign
    local fr=Instance.new("Frame",sg); fr.Size=UDim2.new(1,0,1,0); fr.BackgroundTransparency=1
    local tl=Instance.new("TextLabel",fr); tl.Size=UDim2.new(1,0,1,0)
    tl.BackgroundTransparency=1; tl.Text="🎯  PRACTICE NETS"
    tl.TextColor3=Color3.fromRGB(80,255,80); tl.Font=Enum.Font.GothamBold; tl.TextScaled=true

    -- Spectator bench beside entrance
    local benchSeat=part(practiceFolder,"SpecBench",
        Vector3.new(8,0.3,1.5),
        CFrame.new(CX+22,0.75,CZ+20),
        Color3.fromRGB(150,100,50),Enum.Material.Wood)
    CollectionService:AddTag(benchSeat,"Bench")
    part(practiceFolder,"SpecBenchBack",
        Vector3.new(8,1.2,0.25),
        CFrame.new(CX+22,1.45,CZ+19.25),
        Color3.fromRGB(150,100,50),Enum.Material.Wood)

    -- (Note: Entrance walkway is handled cleanly in DecorationBuilder to prevent overlapping)

    print("[PracticeAreaBuilder] Built.")
end

return PracticeAreaBuilder
