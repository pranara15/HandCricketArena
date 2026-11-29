--[[
    EnvironmentManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Controls all dynamic environment & sky animation systems:
      • Day / Night / Sunset lighting cycle
      • Animated Sky Above Effects:
        - Cruising Cricket Premier League Airship (Blimp) with LED display & propellers
        - Volumetric layered drifting cloud clusters
        - High-altitude celestial stardust & golden motes particle VFX
        - Periodic shooting star / meteor streaks across the sky dome
        - Searchlights scanning the stadium from above
      • Stadium Floodlight Towers with soft, warm illumination
      • Atmosphere, Bloom, and SunRays post-processing

    Location in Studio: ServerScriptService > Managers > EnvironmentManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting          = game:GetService("Lighting")
local Workspace         = game:GetService("Workspace")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local Remotes    = ReplicatedStorage:WaitForChild("Remotes", 15)
local Events     = Remotes:WaitForChild("Events", 10)
local lightingRE = Events:WaitForChild(Enums.RemoteEvent.LightingPresetSync, 10) :: RemoteEvent

local EnvironmentManager = {}

-- ─── Default Lighting Presets ──────────────────────────────────────────────────
local DEFAULT_PRESETS = {
    Day = {
        ClockTime                = 14.5,
        Brightness               = 0.85,
        Ambient                  = Color3.fromRGB(60, 65, 75),
        OutdoorAmbient           = Color3.fromRGB(85, 95, 110),
        ColorShift_Top           = Color3.fromRGB(255, 250, 240),
        ColorShift_Bottom        = Color3.fromRGB(180, 190, 205),
        EnvironmentDiffuseScale  = 0.3,
        EnvironmentSpecularScale = 0.1,
        ExposureCompensation     = -0.15,
        FogEnd                   = 1400,
        FogColor                 = Color3.fromRGB(190, 215, 245),
    },
    Sunset = {
        ClockTime                = 17.8,
        Brightness               = 0.65,
        Ambient                  = Color3.fromRGB(55, 50, 60),
        OutdoorAmbient           = Color3.fromRGB(80, 70, 80),
        ColorShift_Top           = Color3.fromRGB(255, 180, 110),
        ColorShift_Bottom        = Color3.fromRGB(120, 80, 120),
        EnvironmentDiffuseScale  = 0.3,
        EnvironmentSpecularScale = 0.1,
        ExposureCompensation     = -0.1,
        FogEnd                   = 1100,
        FogColor                 = Color3.fromRGB(240, 160, 130),
    },
    Night = {
        ClockTime                = 21.0,
        Brightness               = 0.4,
        Ambient                  = Color3.fromRGB(35, 40, 50),
        OutdoorAmbient           = Color3.fromRGB(45, 50, 65),
        ColorShift_Top           = Color3.fromRGB(180, 200, 230),
        ColorShift_Bottom        = Color3.fromRGB(30, 35, 50),
        EnvironmentDiffuseScale  = 0.25,
        EnvironmentSpecularScale = 0.1,
        ExposureCompensation     = 0.0,
        FogEnd                   = 900,
        FogColor                 = Color3.fromRGB(25, 30, 45),
    },
}

-- ─── Current Preset State ─────────────────────────────────────────────────────
local PRESET_ORDER   = { "Day", "Sunset", "Night" }
local currentPresetIdx = 1
local currentPreset: string = (GameConfig and GameConfig.INITIAL_LIGHTING) or "Day"

-- ─── Apply Lighting Preset ────────────────────────────────────────────────────
local function applyLightingPreset(presetName: string, instant: boolean?)
    local presets = (GameConfig and GameConfig.LIGHTING_PRESETS) or DEFAULT_PRESETS
    local preset = presets[presetName] or DEFAULT_PRESETS[presetName] or DEFAULT_PRESETS.Day

    currentPreset = presetName

    Lighting.GlobalShadows            = true
    Lighting.ShadowSoftness           = 0.4
    Lighting.EnvironmentSpecularScale = preset.EnvironmentSpecularScale or 0.2
    Lighting.EnvironmentDiffuseScale  = preset.EnvironmentDiffuseScale or 0.5
    Lighting.ExposureCompensation     = preset.ExposureCompensation or 0.0

    if instant then
        Lighting.Ambient           = preset.Ambient
        Lighting.OutdoorAmbient    = preset.OutdoorAmbient
        Lighting.Brightness        = preset.Brightness
        Lighting.ClockTime         = preset.ClockTime
        Lighting.FogEnd            = preset.FogEnd
        Lighting.FogColor          = preset.FogColor
        Lighting.ColorShift_Top    = preset.ColorShift_Top
        Lighting.ColorShift_Bottom = preset.ColorShift_Bottom
    else
        local info = TweenInfo.new(5.0, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
        TweenService:Create(Lighting, info, {
            Ambient           = preset.Ambient,
            OutdoorAmbient    = preset.OutdoorAmbient,
            Brightness        = preset.Brightness,
            ClockTime         = preset.ClockTime,
            FogEnd            = preset.FogEnd,
            FogColor          = preset.FogColor,
            ColorShift_Top    = preset.ColorShift_Top,
            ColorShift_Bottom = preset.ColorShift_Bottom,
        }):Play()
    end

    pcall(function()
        lightingRE:FireAllClients(presetName)
    end)
end

-- ─── Day / Night Cycle ────────────────────────────────────────────────────────
function EnvironmentManager.startDayCycle()
    local cycleDuration = GameConfig.DAY_CYCLE_DURATION
    if cycleDuration <= 0 then
        applyLightingPreset(GameConfig.INITIAL_LIGHTING, true)
        return
    end

    applyLightingPreset(PRESET_ORDER[currentPresetIdx], true)

    local segmentDuration = cycleDuration / #PRESET_ORDER
    task.spawn(function()
        while true do
            task.wait(segmentDuration)
            currentPresetIdx = (currentPresetIdx % #PRESET_ORDER) + 1
            applyLightingPreset(PRESET_ORDER[currentPresetIdx], false)
        end
    end)
end

-- ─── Helper Functions for Sky VFX ─────────────────────────────────────────────
local function makePart(parent, name, size, cf, color, material, transparency, canCollide)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = type(cf) == "userdata" and cf or CFrame.new(cf)
    p.Anchored = true
    p.CanCollide = canCollide == nil and false or canCollide
    p.Color = color or Color3.fromRGB(255, 255, 255)
    p.Material = material or Enum.Material.SmoothPlastic
    p.Transparency = transparency or 0
    p.CastShadow = false
    p.Parent = parent
    return p
end

local function makeSphere(parent, name, size, cf, color, material, transparency)
    local p = makePart(parent, name, size, cf, color, material, transparency, false)
    local m = Instance.new("SpecialMesh")
    m.MeshType = Enum.MeshType.Sphere
    m.Parent = p
    return p
end

-- ─── Animated Sky Above Effects ───────────────────────────────────────────────
function EnvironmentManager.spawnClouds(lobbyFolder: Folder)
    local skyEffectsFolder = Instance.new("Folder")
    skyEffectsFolder.Name  = "SkyEffects"
    skyEffectsFolder.Parent = lobbyFolder

    -- ── 1. Volumetric Drifting Clouds ─────────────────────────────────────────
    local cloudsFolder = Instance.new("Folder")
    cloudsFolder.Name  = "Clouds"
    cloudsFolder.Parent = skyEffectsFolder

    local CLOUD_PRESETS = {
        { Size = Vector3.new(90, 10, 45), Altitude = 155, Z = -50,  Speed = 2.5 },
        { Size = Vector3.new(70,  8, 35), Altitude = 170, Z = -160, Speed = 3.2 },
        { Size = Vector3.new(85,  9, 40), Altitude = 160, Z =  30,  Speed = 2.8 },
        { Size = Vector3.new(60,  7, 30), Altitude = 180, Z = -220, Speed = 3.8 },
        { Size = Vector3.new(100, 12, 50), Altitude = 145, Z = -110, Speed = 2.0 },
    }

    for i, cdata in ipairs(CLOUD_PRESETS) do
        local cloud = makeSphere(cloudsFolder, "CloudCluster_" .. i,
            cdata.Size,
            Vector3.new(-220 + (i * 80), cdata.Altitude, cdata.Z),
            Color3.fromRGB(245, 250, 255),
            Enum.Material.SmoothPlastic,
            0.55
        )

        -- Drift animation loop
        local speed = cdata.Speed
        local startX = -280
        local span = 560
        task.spawn(function()
            while cloud and cloud.Parent do
                local curX = startX + ((os.clock() * speed * 4) % span)
                cloud.Position = Vector3.new(curX, cdata.Altitude, cdata.Z)
                task.wait(0.2)
            end
        end)
    end

    -- ── 2. Animated Cricket Premier League Blimp / Airship ───────────────────
    local blimpFolder = Instance.new("Folder")
    blimpFolder.Name  = "Airship"
    blimpFolder.Parent = skyEffectsFolder

    -- Main Airship Envelope (Fuselage)
    local blimpBody = makeSphere(blimpFolder, "BlimpEnvelope",
        Vector3.new(50, 18, 18),
        Vector3.new(0, 140, -95),
        Color3.fromRGB(240, 245, 255),
        Enum.Material.SmoothPlastic,
        0
    )

    -- Blue Racing Stripe
    local blimpStripe = makePart(blimpFolder, "BlimpStripe",
        Vector3.new(46, 3.5, 18.2),
        Vector3.new(0, 140, -95),
        Color3.fromRGB(0, 110, 230),
        Enum.Material.SmoothPlastic
    )

    -- Passenger Gondola underneath
    local gondola = makePart(blimpFolder, "BlimpGondola",
        Vector3.new(18, 5, 6),
        Vector3.new(0, 130, -95),
        Color3.fromRGB(30, 40, 60),
        Enum.Material.Metal
    )

    -- Searchlight under gondola
    local blimpSearchlight = Instance.new("SpotLight")
    blimpSearchlight.Brightness = 0.4
    blimpSearchlight.Range = 120
    blimpSearchlight.Angle = 45
    blimpSearchlight.Color = Color3.fromRGB(180, 230, 255)
    blimpSearchlight.Face = Enum.NormalId.Bottom
    blimpSearchlight.Parent = gondola

    -- LED Billboard on both sides
    for _, side in ipairs({ 1, -1 }) do
        local board = makePart(blimpFolder, "BlimpBoard_" .. side,
            Vector3.new(28, 6, 0.3),
            Vector3.new(0, 140, -95 + (side * 9.2)),
            Color3.fromRGB(10, 15, 30),
            Enum.Material.SmoothPlastic
        )
        local sg = Instance.new("SurfaceGui")
        sg.Face = side == 1 and Enum.NormalId.Front or Enum.NormalId.Back
        sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        sg.PixelsPerStud = 50
        sg.Parent = board

        local bg = Instance.new("Frame", sg)
        bg.Size = UDim2.new(1, 0, 1, 0)
        bg.BackgroundColor3 = Color3.fromRGB(10, 15, 30)
        bg.BorderSizePixel = 0

        local tl = Instance.new("TextLabel", bg)
        tl.Size = UDim2.new(1, 0, 1, 0)
        tl.BackgroundTransparency = 1
        tl.Text = "🏏 HAND CRICKET PREMIER LEAGUE 🏆\n⚡ LIVE IN THE ARENA ⚡"
        tl.TextColor3 = Color3.fromRGB(255, 215, 0)
        tl.Font = Enum.Font.GothamBold
        tl.TextScaled = true
    end

    -- Smooth orbital flight path animation around the campus
    local AIRSHIP_ALTITUDE = 175
    local ORBIT_RX = 170
    local ORBIT_RZ = 260
    local ORBIT_CENTER = Vector3.new(0, AIRSHIP_ALTITUDE, -175)

    task.spawn(function()
        while blimpBody and blimpBody.Parent do
            local t = os.clock() * 0.12
            local px = ORBIT_CENTER.X + math.cos(t) * ORBIT_RX
            local pz = ORBIT_CENTER.Z + math.sin(t) * ORBIT_RZ
            local py = AIRSHIP_ALTITUDE + math.sin(t * 2) * 4

            -- Tangent vector for facing direction
            local tx = -math.sin(t) * ORBIT_RX
            local tz =  math.cos(t) * ORBIT_RZ
            local heading = math.atan2(tx, tz)

            local cf = CFrame.new(px, py, pz) * CFrame.Angles(0, heading + math.rad(90), 0)

            blimpBody.CFrame = cf
            blimpStripe.CFrame = cf
            gondola.CFrame = cf * CFrame.new(0, -9, 0)

            local b1 = blimpFolder:FindFirstChild("BlimpBoard_1")
            if b1 then b1.CFrame = cf * CFrame.new(0, 0, 9.2) end
            local b2 = blimpFolder:FindFirstChild("BlimpBoard_-1")
            if b2 then b2.CFrame = cf * CFrame.new(0, 0, -9.2) end

            task.wait(0.03)
        end
    end)

    -- ── 3. High-Sky Celestial Stardust Particles ──────────────────────────────
    local particleEmitterPart = makePart(skyEffectsFolder, "CelestialParticleEmitter",
        Vector3.new(300, 2, 450),
        Vector3.new(0, 145, -175),
        Color3.fromRGB(255, 255, 255),
        Enum.Material.SmoothPlastic,
        1.0
    )

    local stardust = Instance.new("ParticleEmitter")
    stardust.Name = "Stardust"
    stardust.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 220, 100)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(100, 220, 255)),
        ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 255, 255)),
    })
    stardust.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0.0, 0.4),
        NumberSequenceKeypoint.new(0.5, 0.8),
        NumberSequenceKeypoint.new(1.0, 0.2),
    })
    stardust.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0.0, 0.8),
        NumberSequenceKeypoint.new(0.5, 0.3),
        NumberSequenceKeypoint.new(1.0, 1.0),
    })
    stardust.Rate = 18
    stardust.Speed = NumberRange.new(2, 6)
    stardust.Lifetime = NumberRange.new(6, 12)
    stardust.SpreadAngle = Vector2.new(45, 45)
    stardust.Acceleration = Vector3.new(0, -0.8, 0)
    stardust.EmissionDirection = Enum.NormalId.Bottom
    stardust.LightEmission = 0.8
    stardust.Parent = particleEmitterPart

    -- ── 4. Periodic Shooting Star / Meteor VFX ────────────────────────────────
    task.spawn(function()
        while skyEffectsFolder and skyEffectsFolder.Parent do
            task.wait(math.random(15, 25))
            -- Spawn a shooting star streak across the upper dome
            local startPos = Vector3.new(math.random(-140, 140), math.random(110, 130), -240)
            local endPos   = startPos + Vector3.new(math.random(-80, 80), -35, math.random(120, 180))

            local streak = makePart(skyEffectsFolder, "ShootingStar",
                Vector3.new(0.8, 0.8, 18),
                CFrame.new(startPos, endPos),
                Color3.fromRGB(255, 240, 150),
                Enum.Material.Neon,
                0.2
            )

            local tween = TweenService:Create(streak, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                CFrame = CFrame.new(endPos, endPos + (endPos - startPos)),
                Transparency = 1.0,
                Size = Vector3.new(0.1, 0.1, 28),
            })
            tween:Play()
            task.delay(1.3, function()
                if streak and streak.Parent then streak:Destroy() end
            end)
        end
    end)

    print("[EnvironmentManager] Animated sky effects (airship, clouds, stardust, shooting stars) active.")
end

-- ─── Sync New Players ─────────────────────────────────────────────────────────
function EnvironmentManager.syncNewPlayer(player: Player)
    lightingRE:FireClient(player, currentPreset)
end

-- ─── Atmospheric Post-Processing ─────────────────────────────────────────────
function EnvironmentManager.applyPostProcessing()
    for _, child in ipairs(Lighting:GetChildren()) do
        if child:IsA("PostEffect") or child:IsA("Sky") or child:IsA("Atmosphere") then
            child:Destroy()
        end
    end

    -- Color Correction (Rich contrast, crisp colors, perfectly balanced brightness)
    local cc                = Instance.new("ColorCorrectionEffect")
    cc.Name                 = "MainColorCorrection"
    cc.Brightness           = 0.0
    cc.Contrast             = 0.02
    cc.Saturation           = 0.04
    cc.TintColor            = Color3.fromRGB(255, 255, 255)
    cc.Parent               = Lighting

    -- Bloom (extremely subtle, high threshold of 3.5 to completely stop parts/players from blowing out white)
    local bloom             = Instance.new("BloomEffect")
    bloom.Name              = "MainBloom"
    bloom.Intensity         = 0.02
    bloom.Size              = 6
    bloom.Threshold         = 3.5
    bloom.Parent            = Lighting

    -- Sun Rays (soft, gentle god-rays)
    local sunRays           = Instance.new("SunRaysEffect")
    sunRays.Name            = "MainSunRays"
    sunRays.Intensity       = 0.01
    sunRays.Spread          = 0.2
    sunRays.Parent          = Lighting

    -- Atmosphere (clear, vibrant sky depth, zero blinding glare)
    local atmosphere        = Instance.new("Atmosphere")
    atmosphere.Name         = "MainAtmosphere"
    atmosphere.Density      = 0.20
    atmosphere.Offset       = 0.25
    atmosphere.Color        = Color3.fromRGB(195, 215, 245)
    atmosphere.Decay        = Color3.fromRGB(100, 135, 190)
    atmosphere.Glare        = 0.0
    atmosphere.Haze         = 0.0
    atmosphere.Parent       = Lighting

    -- Sky
    local sky               = Instance.new("Sky")
    sky.Name                = "MainSky"
    sky.SkyboxBk = "rbxassetid://6444884337"
    sky.SkyboxDn = "rbxassetid://6444884337"
    sky.SkyboxFt = "rbxassetid://6444884337"
    sky.SkyboxLf = "rbxassetid://6444884337"
    sky.SkyboxRt = "rbxassetid://6444884337"
    sky.SkyboxUp = "rbxassetid://6444884337"
    sky.Parent   = Lighting
end

-- ─── Stadium Floodlights ─────────────────────────────────────────────────────
local PITCH_CENTER       = Vector3.new(0, 3, -310)
local LIGHT_TOWER_HEIGHT = 65

local TOWER_POSITIONS = {
    Vector3.new( 78, 0, -310),
    Vector3.new(-78, 0, -310),
    Vector3.new( 62, 0, -370),
    Vector3.new(-62, 0, -370),
    Vector3.new( 62, 0, -250),
    Vector3.new(-62, 0, -250),
}

function EnvironmentManager.buildStadiumLights(lobbyFolder: Folder)
    local lightsFolder  = Instance.new("Folder")
    lightsFolder.Name   = "StadiumLights"
    lightsFolder.Parent = lobbyFolder

    local pitchFillPart = Instance.new("Part")
    pitchFillPart.Name = "PitchFillLight"
    pitchFillPart.Size = Vector3.new(4, 4, 4)
    pitchFillPart.Position = Vector3.new(0, 60, -310)
    pitchFillPart.Anchored = true
    pitchFillPart.Transparency = 1
    pitchFillPart.CanCollide = false
    pitchFillPart.Parent = lightsFolder

    local pitchSpot = Instance.new("SpotLight")
    pitchSpot.Brightness = 0.25
    pitchSpot.Range = 90
    pitchSpot.Angle = 75
    pitchSpot.Color = Color3.fromRGB(255, 250, 235)
    pitchSpot.Face = Enum.NormalId.Bottom
    pitchSpot.Shadows = false
    pitchSpot.Parent = pitchFillPart

    for i, basePos in ipairs(TOWER_POSITIONS) do
        local pole = Instance.new("Part")
        pole.Name = "LightTower" .. i
        pole.Size = Vector3.new(3, LIGHT_TOWER_HEIGHT, 3)
        pole.Position = Vector3.new(basePos.X, LIGHT_TOWER_HEIGHT / 2, basePos.Z)
        pole.Anchored = true
        pole.Material = Enum.Material.Metal
        pole.BrickColor = BrickColor.new("Dark grey")
        pole.Parent = lightsFolder

        local towerTopPos = Vector3.new(basePos.X, LIGHT_TOWER_HEIGHT + 1, basePos.Z)
        local lookCF = CFrame.new(towerTopPos, PITCH_CENTER)

        local cross = Instance.new("Part")
        cross.Name = "Crossbar" .. i
        cross.Size = Vector3.new(18, 2, 2)
        cross.CFrame = lookCF * CFrame.Angles(0, math.rad(90), 0)
        cross.Anchored = true
        cross.Material = Enum.Material.Metal
        cross.BrickColor = BrickColor.new("Dark grey")
        cross.Parent = lightsFolder

        local housingPositions = { -7, -3.5, 0, 3.5, 7 }
        for _, xOff in ipairs(housingPositions) do
            local housing = Instance.new("Part")
            housing.Name = "LightBox"
            housing.Size = Vector3.new(2.5, 1.5, 2.5)
            housing.CFrame = lookCF * CFrame.new(xOff, 1.5, 0) * CFrame.Angles(math.rad(25), 0, 0)
            housing.Anchored = true
            housing.Material = Enum.Material.SmoothPlastic
            housing.BrickColor = BrickColor.new("Light grey")
            housing.Parent = lightsFolder

            local spot = Instance.new("SpotLight")
            spot.Brightness = 0.2
            spot.Range = 70
            spot.Angle = 55
            spot.Color = Color3.fromRGB(255, 248, 230)
            spot.Face = Enum.NormalId.Front
            spot.Shadows = false
            spot.Parent = housing

            local light2 = Instance.new("PointLight")
            light2.Brightness = 0.05
            light2.Range = 6
            light2.Color = Color3.fromRGB(255, 248, 200)
            light2.Parent = housing
        end
    end

    print("[EnvironmentManager] Stadium floodlights built (" .. #TOWER_POSITIONS .. " towers with gentle soft lighting).")
end

-- ─── Automatic Workspace Light Sanitizer ──────────────────────────────────────
function EnvironmentManager.sanitizeWorldLights()
    for _, light in ipairs(Workspace:GetDescendants()) do
        if light:IsA("PointLight") then
            if light.Brightness > 0.35 then light.Brightness = 0.25 end
            if light.Range > 28 then light.Range = 20 end
        elseif light:IsA("SpotLight") then
            if light.Brightness > 0.4 then light.Brightness = 0.25 end
        elseif light:IsA("SurfaceLight") then
            if light.Brightness > 0.4 then light.Brightness = 0.25 end
        elseif light:IsA("BasePart") then
            -- Tame glaring neon spheres or blocks
            if light.Material == Enum.Material.Neon then
                if light.Name:find("Globe") or light.Name:find("Lamp") then
                    light.Material = Enum.Material.SmoothPlastic
                elseif light.Transparency < 0.3 and not light.Name:find("Core") then
                    light.Transparency = 0.5
                end
            end
        end
    end
end

-- Run periodic sanitizer to catch dynamically added lights
task.spawn(function()
    while true do
        task.wait(4)
        pcall(EnvironmentManager.sanitizeWorldLights)
    end
end)

function EnvironmentManager.buildAudience(lobbyFolder: Folder)
    print("[EnvironmentManager] Audience handled by StadiumBuilder.")
end

_G["EnvironmentManager"] = EnvironmentManager

print("[EnvironmentManager] Initialized with full sky animation suite.")
