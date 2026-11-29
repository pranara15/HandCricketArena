--[[
    ShopAreaBuilder.lua
    ══════════════════════════════════════════════════════════════════
    Builds the Shop (west-south of lobby):
      • Store building shell (walls, roof, floor, door frame)
      • External sign "CRICKET SHOP" with neon glow
      • 3 display shelves with decorative bats and balls
      • Interior ambient PointLights
      • CollectionService tag "ShopEntrance" on door frame

    No purchasing logic — environment only.

    Location in Studio: ServerScriptService > Builders > ShopAreaBuilder
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local CollectionService = game:GetService("CollectionService")

local ShopAreaBuilder = {}

local function part(parent,name,size,cf,color,material,transparency)
    local p=Instance.new("Part")
    p.Name=name;p.Size=size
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

local function sphere(parent,name,size,cf,color,material)
    local p=part(parent,name,size,cf,color,material)
    local m=Instance.new("SpecialMesh");m.MeshType=Enum.MeshType.Sphere;m.Parent=p;return p
end

local function addLight(p,b,r,c)
    local l=Instance.new("PointLight")
    l.Brightness=math.clamp((b or 2)*0.08, 0.05, 0.22)
    l.Range=math.min(r or 16, 14)
    l.Color=c
    l.Parent=p
    return l
end

local function addSGLabel(p3d,text,textColor,bgColor)
    local sg=Instance.new("SurfaceGui")
    sg.Face=Enum.NormalId.Front
    sg.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;sg.PixelsPerStud=50;sg.Parent=p3d
    local fr=Instance.new("Frame",sg);fr.Size=UDim2.new(1,0,1,0)
    fr.BackgroundColor3=bgColor or Color3.fromRGB(10,18,50);fr.BorderSizePixel=0
    Instance.new("UICorner",fr).CornerRadius=UDim.new(0,10)
    local tl=Instance.new("TextLabel",fr);tl.Size=UDim2.new(1,0,1,0)
    tl.BackgroundTransparency=1;tl.Text=text
    tl.TextColor3=textColor or Color3.fromRGB(255,215,0)
    tl.Font=Enum.Font.GothamBold;tl.TextScaled=true
end

-- Simple bat shape: wide blade + narrow handle
local function makeDisplayBat(parent, pos, rotY)
    local cf = CFrame.new(pos)*CFrame.Angles(0,math.rad(rotY),0)*CFrame.Angles(0,0,math.rad(30))
    -- Blade
    part(parent,"DisplayBatBlade",Vector3.new(0.2,3.5,1.1),cf*CFrame.new(0,0,0),
        Color3.fromRGB(200,160,80),Enum.Material.Wood)
    -- Handle
    part(parent,"DisplayBatHandle",Vector3.new(0.15,1.8,0.35),cf*CFrame.new(0,-2.6,0),
        Color3.fromRGB(140,100,50),Enum.Material.Wood)
end

local function makeDisplayBall(parent, pos)
    sphere(parent,"DisplayBall",Vector3.new(0.8,0.8,0.8),CFrame.new(pos),
        Color3.fromRGB(180,30,30),Enum.Material.SmoothPlastic)
end

function ShopAreaBuilder.build(lobbyFolder: Folder, config: { [string]: any })
    local shopFolder=Instance.new("Folder")
    shopFolder.Name="ShopArea";shopFolder.Parent=lobbyFolder

    local CX=config.SHOP_CENTER.X
    local CZ=config.SHOP_CENTER.Z
    local W,D,H = 40, 28, 18

    -- ── Elevated Boutique Pavilion (Y = 0.6) ─────────────────────────────
    -- Retaining base
    part(shopFolder, "ShopSubBase",
        Vector3.new(64, 0.4, 44),
        CFrame.new(CX, 0.2, CZ),
        Color3.fromRGB(160, 155, 145),
        Enum.Material.Sandstone
    )

    -- Main elevated ground
    part(shopFolder, "ShopGround",
        Vector3.new(60, 0.6, 40),
        CFrame.new(CX, 0.6, CZ),
        Color3.fromRGB(35, 40, 60),
        Enum.Material.SmoothPlastic
    )

    -- Entrance step ramp connecting to Promenade West walkway
    part(shopFolder, "ShopEntranceRamp",
        Vector3.new(16, 0.35, 12),
        CFrame.new(CX + 15, 0.2, CZ),
        Color3.fromRGB(210, 200, 185),
        Enum.Material.Sandstone
    )

    -- ── Building Shell (Shop Pavilion) ─────────────────────────────────────────
    -- Back wall
    part(shopFolder,"ShopBackWall",Vector3.new(W,H,1),
        CFrame.new(CX,H/2+0.6,CZ-D/2),Color3.fromRGB(50,55,75),Enum.Material.SmoothPlastic)
    -- Left wall
    part(shopFolder,"ShopLeftWall",Vector3.new(1,H,D),
        CFrame.new(CX-W/2,H/2+0.6,CZ),Color3.fromRGB(50,55,75),Enum.Material.SmoothPlastic)
    -- Right wall
    part(shopFolder,"ShopRightWall",Vector3.new(1,H,D),
        CFrame.new(CX+W/2,H/2+0.6,CZ),Color3.fromRGB(50,55,75),Enum.Material.SmoothPlastic)
    -- Front wall (left section)
    part(shopFolder,"ShopFrontL",Vector3.new((W-12)/2,H,1),
        CFrame.new(CX-(W+12)/4,H/2+0.6,CZ+D/2),Color3.fromRGB(50,55,75),Enum.Material.SmoothPlastic)
    -- Front wall (right section)
    part(shopFolder,"ShopFrontR",Vector3.new((W-12)/2,H,1),
        CFrame.new(CX+(W+12)/4,H/2+0.6,CZ+D/2),Color3.fromRGB(50,55,75),Enum.Material.SmoothPlastic)
    -- Above doorway
    part(shopFolder,"ShopDoorTop",Vector3.new(12,H-10,1),
        CFrame.new(CX,H-(H-10)/2+0.6,CZ+D/2),Color3.fromRGB(50,55,75),Enum.Material.SmoothPlastic)

    -- Door frame
    local doorFrame = part(shopFolder, "ShopDoorTrigger",
        Vector3.new(12, 10, 2),
        CFrame.new(CX, H * 0.35 + 0.5, CZ + D / 2 + 0.1),
        Color3.fromRGB(120, 80, 40),
        Enum.Material.Wood,
        0.4
    )
    CollectionService:AddTag(doorFrame, "ShopEntrance")
    addLight(doorFrame, 1, 14, Color3.fromRGB(255, 200, 100))

    -- Roof (sloped: wedge)
    local roofBase=part(shopFolder,"ShopRoof",Vector3.new(W+2,1.5,D+2),
        CFrame.new(CX,H+0.75+0.6,CZ),Color3.fromRGB(80,50,30),Enum.Material.SmoothPlastic)
    -- Roof ridge
    part(shopFolder,"RoofRidge",Vector3.new(W+2.5,0.8,0.8),
        CFrame.new(CX,H+1.6+0.6,CZ),Color3.fromRGB(255,180,0),Enum.Material.SmoothPlastic,0.0)

    -- ── External Sign ────────────────────────────────────────────────────────
    local extSign=part(shopFolder,"ShopSign",
        Vector3.new(22,4,0.5),
        CFrame.new(CX,H+4.5+0.6,CZ+D/2),
        Color3.fromRGB(10,20,50),Enum.Material.SmoothPlastic)
    addSGLabel(extSign,"🛒  CRICKET SHOP",Color3.fromRGB(255,215,0))
    addLight(extSign,1,16,Color3.fromRGB(255,215,0))

    -- ── Interior Shelves ─────────────────────────────────────────────────────
    local shelfPositions={
        {CX-10, CZ-8, -3},   -- left wall shelf, facing interior
        {CX,    CZ-8,  0},   -- center shelf
        {CX+10, CZ-8,  3},   -- right wall shelf
    }
    for i,sp in ipairs(shelfPositions) do
        -- Shelf backing
        part(shopFolder,"ShelfBack"..i,Vector3.new(7,8,0.3),
            CFrame.new(sp[1],4.5+0.6,sp[2]),
            Color3.fromRGB(150,120,80),Enum.Material.Wood)
        -- 3 horizontal planks
        for shelf=1,3 do
            part(shopFolder,"ShelfPlank"..i..shelf,Vector3.new(6.8,0.2,1.2),
                CFrame.new(sp[1],1.5+shelf*2+0.6,sp[2]+0.75),
                Color3.fromRGB(180,140,90),Enum.Material.Wood)
        end
        -- Display items on each plank
        makeDisplayBat(shopFolder,Vector3.new(sp[1]-2,3.5+0.6,sp[2]+0.7),sp[3])
        makeDisplayBat(shopFolder,Vector3.new(sp[1]+1,3.5+0.6,sp[2]+0.7),sp[3]+15)
        makeDisplayBall(shopFolder,Vector3.new(sp[1]+2.2,3.6+0.6,sp[2]+0.7))
        makeDisplayBall(shopFolder,Vector3.new(sp[1]-1.5,5.6+0.6,sp[2]+0.7))
    end

    -- Interior ceiling lights
    for _,cx2 in ipairs({CX-7,CX,CX+7}) do
        local lg=sphere(shopFolder,"ShopLight",Vector3.new(0.8,0.8,0.8),
            CFrame.new(cx2,H-1+0.6,CZ-2),
            Color3.fromRGB(255,248,225),Enum.Material.SmoothPlastic)
        addLight(lg,1.5,12,Color3.fromRGB(255,235,180))
    end

    print("[ShopAreaBuilder] Built.")
end

return ShopAreaBuilder
