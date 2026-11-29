--[[
    LobbyIslandBuilder.lua
    ══════════════════════════════════════════════════════════════════
    Builds the master grass foundation and natural island landscape
    underneath the entire Hand Cricket Arena lobby AND Stadium.

    EXPANDED ARENA CAMPUS DIMENSIONS:
      • Covers the full Stadium Arena (Z = -310, R = 125) with zero overhangs.
      • Single continuous, seamless Master Grass Foundation (Top = Y: 0.0)
      • Stepped terraces (Y: -3.0, Y: -6.0) around outer perimeter
      • Slate retaining cliff walls (Y: -22.0 to -6.0)
      • Outfield chalk border at Y: 0.04 (no coplanar clipping)
      • Solid, anchored, completely collision-safe at all camera angles

    Location in Studio: ServerScriptService > Builders > LobbyIslandBuilder
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local Workspace = game:GetService("Workspace")

local LobbyIslandBuilder = {}

-- ─── Helper Functions ─────────────────────────────────────────────────────────
local function part(parent, name, size, cf, color, material, transparency)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = type(cf) == "userdata" and cf or CFrame.new(cf)
    p.Anchored = true
    p.CanCollide = true
    p.Color = color or Color3.fromRGB(76, 140, 52)
    p.Material = material or Enum.Material.Grass
    p.Transparency = transparency or 0
    p.CastShadow = true
    p.Parent = parent
    return p
end

-- ─── Master Island Construction ───────────────────────────────────────────────
function LobbyIslandBuilder.build(lobbyFolder: Folder, _config: { [string]: any })
    -- ── 0. Neutralize any default Workspace Baseplate ────────────────────────
    for _, child in ipairs(Workspace:GetChildren()) do
        if child:IsA("BasePart") and (child.Name:lower():find("baseplate") or child.Name:lower() == "ground") then
            child.Transparency = 1
            child.CanCollide = false
            child.Position = Vector3.new(0, -100, 0) -- Sink below world
        end
    end

    local foundationFolder = Instance.new("Folder")
    foundationFolder.Name = "Foundation"
    foundationFolder.Parent = lobbyFolder

    -- ── 1. Single Seamless Master Grass Foundation (Top Surface = Y: 0.0) ────
    -- Expanded to cover X: -190 to 190 (380 wide), Z: -475 to 125 (600 deep, Center Z = -175)
    -- Thickness = 10 studs (from Y = -10 to Y = 0.0) -> Single solid part = Zero seams/Z-fighting
    local GRASS_COLOR = Color3.fromRGB(76, 140, 52)
    part(foundationFolder, "MasterGrassFoundation",
        Vector3.new(380, 10, 600),
        Vector3.new(0, -5, -175),
        GRASS_COLOR,
        Enum.Material.Grass
    )

    -- ── 2. Natural Outer Contours & Terraces (Stepped Elevation) ──────────────
    -- Terrace 1: Top surface at Y = -3.0, thickness 6 (center Y = -6.0)
    local TERRACE1_COLOR = Color3.fromRGB(68, 128, 48)
    local t1Slabs = {
        { Name = "Terrace1_North", Size = Vector3.new(380, 6, 20),  Pos = Vector3.new(   0, -6, -485) },
        { Name = "Terrace1_South", Size = Vector3.new(380, 6, 20),  Pos = Vector3.new(   0, -6,  135) },
        { Name = "Terrace1_West",  Size = Vector3.new( 20, 6, 640), Pos = Vector3.new(-200, -6, -175) },
        { Name = "Terrace1_East",  Size = Vector3.new( 20, 6, 640), Pos = Vector3.new( 200, -6, -175) },
    }
    for _, t in ipairs(t1Slabs) do
        part(foundationFolder, t.Name, t.Size, t.Pos, TERRACE1_COLOR, Enum.Material.Grass)
    end

    -- Terrace 2: Top surface at Y = -6.0, thickness 6 (center Y = -9.0)
    local TERRACE2_COLOR = Color3.fromRGB(60, 115, 42)
    local t2Slabs = {
        { Name = "Terrace2_North", Size = Vector3.new(420, 6, 20),  Pos = Vector3.new(   0, -9, -505) },
        { Name = "Terrace2_South", Size = Vector3.new(420, 6, 20),  Pos = Vector3.new(   0, -9,  155) },
        { Name = "Terrace2_West",  Size = Vector3.new( 20, 6, 680), Pos = Vector3.new(-220, -9, -175) },
        { Name = "Terrace2_East",  Size = Vector3.new( 20, 6, 680), Pos = Vector3.new( 220, -9, -175) },
    }
    for _, t in ipairs(t2Slabs) do
        part(foundationFolder, t.Name, t.Size, t.Pos, TERRACE2_COLOR, Enum.Material.Grass)
    end

    -- ── 3. Slate Cliff Retaining Base (Y = -22.0 to -6.0, Center = Y = -14.0) ─
    local CLIFF_COLOR = Color3.fromRGB(48, 52, 60)
    local cliffWalls = {
        { Name = "Cliff_North", Size = Vector3.new(460, 16, 20),  Pos = Vector3.new(   0, -14, -525) },
        { Name = "Cliff_South", Size = Vector3.new(460, 16, 20),  Pos = Vector3.new(   0, -14,  175) },
        { Name = "Cliff_West",  Size = Vector3.new( 20, 16, 720), Pos = Vector3.new(-240, -14, -175) },
        { Name = "Cliff_East",  Size = Vector3.new( 20, 16, 720), Pos = Vector3.new( 240, -14, -175) },
    }
    for _, c in ipairs(cliffWalls) do
        part(foundationFolder, c.Name, c.Size, c.Pos, CLIFF_COLOR, Enum.Material.Slate)
    end

    -- ── 4. Outfield Boundary Perimeter Line (Cricket Chalk Trim at Y = 0.04) ──
    local CHALK_COLOR = Color3.fromRGB(240, 240, 240)
    local chalkLines = {
        { Name = "Chalk_North", Size = Vector3.new(376, 0.06, 1.2), Pos = Vector3.new(   0, 0.03, -472) },
        { Name = "Chalk_South", Size = Vector3.new(376, 0.06, 1.2), Pos = Vector3.new(   0, 0.03,  122) },
        { Name = "Chalk_West",  Size = Vector3.new( 1.2, 0.06, 592), Pos = Vector3.new(-188, 0.03, -175) },
        { Name = "Chalk_East",  Size = Vector3.new( 1.2, 0.06, 592), Pos = Vector3.new( 188, 0.03, -175) },
    }
    for _, ch in ipairs(chalkLines) do
        local line = part(foundationFolder, ch.Name, ch.Size, ch.Pos, CHALK_COLOR, Enum.Material.SmoothPlastic)
        line.CastShadow = false
    end

    -- ── 5. Invisible Fall-Protection Safety Barrier ──────────────────────────
    local safetyWalls = {
        { Name = "Safety_North", Size = Vector3.new(480, 60, 4),  Pos = Vector3.new(   0, 25, -535) },
        { Name = "Safety_South", Size = Vector3.new(480, 60, 4),  Pos = Vector3.new(   0, 25,  185) },
        { Name = "Safety_West",  Size = Vector3.new( 4, 60, 730), Pos = Vector3.new(-250, 25, -175) },
        { Name = "Safety_East",  Size = Vector3.new( 4, 60, 730), Pos = Vector3.new( 250, 25, -175) },
    }
    for _, sw in ipairs(safetyWalls) do
        local barrier = part(foundationFolder, sw.Name, sw.Size, sw.Pos, Color3.new(1,1,1), Enum.Material.SmoothPlastic, 1)
        barrier.CastShadow = false
    end

    print("[LobbyIslandBuilder] Expanded master grass foundation created covering the stadium and all lobby facilities.")
end

return LobbyIslandBuilder
