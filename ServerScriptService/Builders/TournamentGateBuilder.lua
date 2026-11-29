--[[
    TournamentGateBuilder.lua
    ══════════════════════════════════════════════════════════════════
    Builds the Tournament Stadium Entrance (far south of lobby):
      • Two massive tower pillars (30+ studs tall)
      • Grand connecting arch with neon trim
      • Giant digital scoreboard display (SurfaceGui)
      • Countdown board (placeholder)
      • 6 firework launch tubes pointing skyward
      • Decorative banners and flags
      • CollectionService tag "TournamentGate" on entrance

    Location in Studio: ServerScriptService > Builders > TournamentGateBuilder
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local CollectionService = game:GetService("CollectionService")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")

local TournamentGateBuilder = {}

local function part(parent,name,size,cf,color,material,transparency)
    local p=Instance.new("Part");p.Name=name;p.Size=size
    p.CFrame=type(cf)=="userdata" and cf or CFrame.new(cf)
    p.Anchored=true;p.CanCollide=true
    p.Color=color or Color3.fromRGB(200,200,200)
    p.Material=material or Enum.Material.SmoothPlastic
    p.Transparency=transparency or 0;p.Parent=parent;return p
end

local function cylinder(parent,name,size,cf,color,material)
    local p=part(parent,name,size,cf,color,material)
    Instance.new("CylinderMesh").Parent=p;return p
end

local function addLight(p,b,r,c)
    local l=Instance.new("PointLight")
    l.Brightness=math.clamp((b or 2)*0.08, 0.05, 0.25)
    l.Range=math.min(r or 18, 16)
    l.Color=c
    l.Parent=p
    return l
end

local function addSG(p3d, lines)
    local sg=Instance.new("SurfaceGui")
    sg.Face=Enum.NormalId.Front
    sg.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;sg.PixelsPerStud=50;sg.Parent=p3d
    local bg=Instance.new("Frame",sg);bg.Size=UDim2.new(1,0,1,0)
    bg.BackgroundColor3=Color3.fromRGB(5,10,25);bg.BorderSizePixel=0
    local yOff=0
    local heights={0.3,0.22,0.2,0.18}
    for i,line in ipairs(lines) do
        local h=heights[i] or 0.2
        local tl=Instance.new("TextLabel",bg)
        tl.Size=UDim2.new(1,-10,h,0);tl.Position=UDim2.new(0,5,yOff,0)
        tl.BackgroundTransparency=1;tl.Text=line.text
        tl.TextColor3=line.color or Color3.fromRGB(255,255,255)
        tl.Font=line.bold and Enum.Font.GothamBold or Enum.Font.Gotham
        tl.TextScaled=true
        yOff=yOff+h
    end
end

function TournamentGateBuilder.build(lobbyFolder: Folder, config: { [string]: any })
    local tFolder=Instance.new("Folder")
    tFolder.Name="TournamentGate";tFolder.Parent=lobbyFolder

    local CX=config.TOURNAMENT_CENTER.X
    local CZ=config.TOURNAMENT_CENTER.Z

    -- ── Elevated Gate Plaza (Y = 0.8) ─────────────────────────────────────
    -- Retaining foundation base
    part(tFolder, "GateSubBase",
        Vector3.new(94, 0.4, 44),
        CFrame.new(CX, 0.2, CZ),
        Color3.fromRGB(160, 155, 145),
        Enum.Material.Sandstone
    )

    -- Main elevated ground
    part(tFolder, "GateGround",
        Vector3.new(90, 0.6, 40),
        CFrame.new(CX, 0.7, CZ),
        Color3.fromRGB(35, 45, 70),
        Enum.Material.SmoothPlastic
    )

    -- Front entrance ramp connecting to Tournament Way Walkway
    part(tFolder, "GateEntranceRamp",
        Vector3.new(16, 0.35, 14),
        CFrame.new(CX, 0.2, CZ + 25),
        Color3.fromRGB(210, 200, 185),
        Enum.Material.Sandstone
    )

    -- ── Two Flanking Towers ───────────────────────────────────────────────────
    local TOWER_H, TOWER_GAP = 30, 28
    for _,xDir in ipairs({-1,1}) do
        local tx=CX+xDir*TOWER_GAP
        -- Main tower shaft (tapered look with tiered cylinders)
        cylinder(tFolder,"TowerBase"..xDir,Vector3.new(8,4,8),
            CFrame.new(tx,2,CZ),
            Color3.fromRGB(50,60,85),Enum.Material.SmoothPlastic)
        cylinder(tFolder,"TowerShaft"..xDir,Vector3.new(5,TOWER_H-4,5),
            CFrame.new(tx,(TOWER_H-4)/2+4,CZ),
            Color3.fromRGB(35,45,70),Enum.Material.SmoothPlastic)
        -- Tower accent rings
        for r=1,3 do
            cylinder(tFolder,"TowerRing"..xDir.."_"..r,Vector3.new(5.6,0.5,5.6),
                CFrame.new(tx,r*8,CZ),
                Color3.fromRGB(255,215,0),Enum.Material.SmoothPlastic)
        end
        -- Tower top platform
        part(tFolder,"TowerTop"..xDir,Vector3.new(10,2,10),
            CFrame.new(tx,TOWER_H+1,CZ),
            Color3.fromRGB(40,50,80),Enum.Material.SmoothPlastic)
        -- Beacon light on tower
        local beacon=cylinder(tFolder,"TowerBeacon"..xDir,Vector3.new(2,3,2),
            CFrame.new(tx,TOWER_H+3.5,CZ),
            Color3.fromRGB(255,215,0),Enum.Material.SmoothPlastic)
        addLight(beacon,1.5,16,Color3.fromRGB(255,220,50))
        -- Beacon pulse (RunService)
        local phase = xDir * math.pi / 2
        RunService.Heartbeat:Connect(function()
            if beacon and beacon.Parent then
                local l=beacon:FindFirstChild("PointLight") or beacon:FindFirstChildWhichIsA("PointLight")
                if l then
                    l.Brightness = 0.2 + math.sin(os.clock()*2+phase)*0.06
                end
            end
        end)
    end

    -- ── Grand Arch ────────────────────────────────────────────────────────────
    part(tFolder,"GrandArch",Vector3.new(TOWER_GAP*2-6,5,5),
        CFrame.new(CX,TOWER_H+2.5,CZ),
        Color3.fromRGB(20,28,55),Enum.Material.SmoothPlastic)
    part(tFolder,"GrandArchNeon",Vector3.new(TOWER_GAP*2-4,0.6,5.5),
        CFrame.new(CX,TOWER_H+5.1,CZ),
        Color3.fromRGB(255,215,0),Enum.Material.SmoothPlastic,0.0)

    -- Arch gate label
    local archLabel=part(tFolder,"ArchLabel",Vector3.new(24,4.5,0.5),
        CFrame.new(CX,TOWER_H+3,CZ-2.6),
        Color3.fromRGB(5,10,25),Enum.Material.SmoothPlastic)
    addSG(archLabel,{
        {text="🏆  TOURNAMENT STADIUM",    color=Color3.fromRGB(255,215,0), bold=true},
        {text="Champions are made here",   color=Color3.fromRGB(200,200,200),bold=false},
    })
    addLight(archLabel,1,16,Color3.fromRGB(255,215,0))

    -- Tag the ground area for interactions
    local gateZone=part(tFolder,"GateZone",Vector3.new(40,0.3,15),
        CFrame.new(CX,0.75,CZ+5),
        Color3.fromRGB(255,215,0),Enum.Material.SmoothPlastic,0.85)
    gateZone.CanCollide=false
    CollectionService:AddTag(gateZone,"TournamentGate")

    -- ── Giant Digital Scoreboard ──────────────────────────────────────────────
    local BOARD_W, BOARD_H = 44, 14
    local board=part(tFolder,"MainScoreboard",Vector3.new(BOARD_W,BOARD_H,0.8),
        CFrame.new(CX,TOWER_H+14+BOARD_H/2,CZ-1),
        Color3.fromRGB(5,10,25),Enum.Material.SmoothPlastic)
    addSG(board,{
        {text="🏏  HAND CRICKET ARENA",           color=Color3.fromRGB(255,215,0),bold=true},
        {text="Live Matches · Ranked Season 1",    color=Color3.fromRGB(180,180,255),bold=false},
        {text="⭐  Champions Cup — COMING SOON",  color=Color3.fromRGB(255,150,50),bold=true},
        {text="🔴 LIVE  |  Stay tuned for Season 1 Launch!", color=Color3.fromRGB(200,200,200),bold=false},
    })
    addLight(board,1,20,Color3.fromRGB(100,150,255))

    -- Scoreboard frame trim
    for _,side in ipairs({
        {BOARD_W/2+0.5,0,0.5}, {-BOARD_W/2-0.5,0,0.5},
        {0,BOARD_H/2+0.3,0.5},{0,-BOARD_H/2-0.3,0.5}
    }) do
        part(tFolder,"BoardTrim",
            side[1]~=0 and Vector3.new(0.4,BOARD_H+1,1.2) or Vector3.new(BOARD_W+2,0.4,1.2),
            CFrame.new(CX+side[1], TOWER_H+14+BOARD_H/2+side[2], CZ+side[3]),
            Color3.fromRGB(255,215,0),Enum.Material.SmoothPlastic,0.0)
    end

    -- ── Countdown Display ─────────────────────────────────────────────────────
    local countdown=part(tFolder,"CountdownBoard",Vector3.new(18,7,0.5),
        CFrame.new(CX,7.5,CZ-0.4),
        Color3.fromRGB(5,10,25),Enum.Material.SmoothPlastic)
    addSG(countdown,{
        {text="NEXT EVENT",         color=Color3.fromRGB(255,150,50), bold=true},
        {text="⏱  --:--:--",        color=Color3.fromRGB(255,215,0),  bold=true},
        {text="Season 1 Launch",    color=Color3.fromRGB(180,180,180),bold=false},
    })
    addLight(countdown,2,18,Color3.fromRGB(255,150,50))

    -- ── Firework Launch Tubes ─────────────────────────────────────────────────
    local TUBE_POSITIONS = {
        {CX-40,0,CZ+30},{CX+40,0,CZ+30},
        {CX-25,0,CZ+35},{CX+25,0,CZ+35},
        {CX-55,0,CZ+25},{CX+55,0,CZ+25},
    }
    for i,tp in ipairs(TUBE_POSITIONS) do
        cylinder(tFolder,"FireworkTube"..i,Vector3.new(1.2,6,1.2),
            CFrame.new(tp[1],3,tp[2]),
            Color3.fromRGB(60,60,70),Enum.Material.Metal)
        cylinder(tFolder,"FireworkRim"..i,Vector3.new(1.8,0.4,1.8),
            CFrame.new(tp[1],6.2,tp[2]),
            Color3.fromRGB(255,215,0),Enum.Material.Neon)
    end

    -- ── Decorative Flags ─────────────────────────────────────────────────────
    local FLAG_COLORS={
        Color3.fromRGB(200,50,50), Color3.fromRGB(255,215,0),
        Color3.fromRGB(50,150,200),Color3.fromRGB(200,50,200),
    }
    for i=1,8 do
        local xPos=CX-35+(i-1)*10
        local yOff=math.sin((i-1)/7*math.pi)*(-3)
        cylinder(tFolder,"FlagPole"..i,Vector3.new(0.3,16,0.3),
            CFrame.new(xPos,8,CZ+40),
            Color3.fromRGB(150,150,160),Enum.Material.Metal)
        part(tFolder,"Flag"..i,Vector3.new(4,2.5,0.1),
            CFrame.new(xPos+2.2,15.5+yOff,CZ+40),
            FLAG_COLORS[((i-1)%#FLAG_COLORS)+1],Enum.Material.SmoothPlastic)
    end

    print("[TournamentGateBuilder] Built.")
end

return TournamentGateBuilder
