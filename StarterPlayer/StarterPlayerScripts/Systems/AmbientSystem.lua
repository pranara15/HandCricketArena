--[[
    AmbientSystem.client.lua
    ══════════════════════════════════════════════════════════════════
    Client-side ambient atmosphere:
      • Plays lobby music and crowd ambience (via SoundService streams)
      • Spawns bird "particles" (small parts) that fly across the sky
        occasionally, following a spline-like arc, then despawn
      • Responds to LightingPresetSync RemoteEvent to adjust ambient
        volume and particle rates for day vs night

    Note: Background music is played by LobbyManager on the server
    via SoundService — clients receive it automatically. This script
    manages per-client atmosphere adjustments.

    Location in Studio: StarterPlayer > StarterPlayerScripts > Systems > AmbientSystem
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local TweenService      = game:GetService("TweenService")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SoundUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("SoundUtil"))
local MathUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("MathUtil"))

local LocalPlayer = Players.LocalPlayer

local AmbientSystem = {}

-- ─── Bird Flock Simulation ────────────────────────────────────────────────────
local BIRD_COLORS = {
    Color3.fromRGB(30, 30, 30),
    Color3.fromRGB(80, 70, 60),
    Color3.fromRGB(50, 60, 70),
}
local BIRD_HEIGHT_RANGE = { 80, 140 }  -- studs above ground
local BIRD_SPAWN_INTERVAL = { 8, 20 }  -- seconds between flocks
local BIRDS_PER_FLOCK  = { 4, 9 }

local _birdFolder: Folder? = nil

local function spawnBird(startPos: Vector3, endPos: Vector3, arcHeight: number)
    if not _birdFolder then return end

    local bird      = Instance.new("Part")
    bird.Name       = "Bird"
    bird.Size       = Vector3.new(1.8, 0.3, 0.8)
    bird.Shape      = Enum.PartType.Block
    bird.Color      = BIRD_COLORS[math.random(1, #BIRD_COLORS)]
    bird.Material   = Enum.Material.SmoothPlastic
    bird.Anchored   = true
    bird.CanCollide = false
    bird.CastShadow = false
    bird.CFrame     = CFrame.new(startPos, endPos)
    bird.Parent     = _birdFolder

    -- Wing mesh suggestion (wedge on top)
    local wing = Instance.new("WedgePart")
    wing.Size  = Vector3.new(0.3, 0.4, 0.8)
    wing.CFrame = bird.CFrame * CFrame.new(0, 0.3, 0) * CFrame.Angles(0,0,math.rad(-30))
    wing.Anchored = true
    wing.CanCollide = false
    wing.Color = bird.Color
    wing.Material = Enum.Material.SmoothPlastic
    wing.Parent = _birdFolder

    local TRAVEL_TIME = math.random(6, 12)
    local info = TweenInfo.new(TRAVEL_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

    -- Bezier arc: midpoint elevated by arcHeight
    local mid = (startPos + endPos) / 2 + Vector3.new(0, arcHeight, 0)

    -- Simulate arc by tweening through 20 steps
    task.spawn(function()
        for step = 1, 20 do
            local t = step / 20
            -- Quadratic bezier
            local pt = (1-t)^2 * startPos + 2*(1-t)*t * mid + t^2 * endPos
            local nextT = (step+1) / 20
            local nextPt = (1-nextT)^2 * startPos + 2*(1-nextT)*nextT * mid + nextT^2 * endPos

            local segTime = TRAVEL_TIME / 20
            local cf = CFrame.new(pt, nextPt)
            TweenService:Create(bird, TweenInfo.new(segTime, Enum.EasingStyle.Linear), { CFrame = cf }):Play()
            TweenService:Create(wing, TweenInfo.new(segTime, Enum.EasingStyle.Linear),
                { CFrame = cf * CFrame.new(0, 0.3, 0) * CFrame.Angles(0,0,math.rad(-30)) }):Play()
            task.wait(segTime)

            -- Wing flap: oscillate rotation
            if step % 3 == 0 then
                local flapAngle = math.sin(step * 1.5) * 25
                TweenService:Create(wing,
                    TweenInfo.new(0.15, Enum.EasingStyle.Sine),
                    { CFrame = cf * CFrame.new(0, 0.3, 0) * CFrame.Angles(0,0,math.rad(flapAngle)) }):Play()
            end
        end
        -- Cleanup
        bird:Destroy()
        wing:Destroy()
    end)
end

local function spawnFlock()
    local count  = math.random(BIRDS_PER_FLOCK[1], BIRDS_PER_FLOCK[2])
    local startX = math.random(-200, -100)
    local endX   = math.random(100, 200)
    local startZ = math.random(-200, 100)
    local y      = math.random(BIRD_HEIGHT_RANGE[1], BIRD_HEIGHT_RANGE[2])
    local arc    = math.random(20, 45)

    for i = 1, count do
        local scatter = Vector3.new(
            math.random(-10, 10),
            math.random(-5, 5),
            math.random(-8, 8)
        )
        task.delay(i * 0.3, function()
            spawnBird(
                Vector3.new(startX + scatter.X, y + scatter.Y, startZ + scatter.Z),
                Vector3.new(endX   + scatter.X, y + scatter.Y, startZ + scatter.Z + math.random(-30,30)),
                arc
            )
        end)
    end
end

local function startBirdLoop()
    while true do
        task.wait(MathUtil.randomFloat(BIRD_SPAWN_INTERVAL[1], BIRD_SPAWN_INTERVAL[2]))
        spawnFlock()
    end
end

-- ─── Client Wind Sound ────────────────────────────────────────────────────────
local function startWindSound()
    local windSound = SoundUtil.create(
        workspace,
        GameConfig.AUDIO.WindAmbient,
        "WindAmbient"
    )
    SoundUtil.play(windSound, 4)
end

-- ─── Lighting Preset Response ─────────────────────────────────────────────────
local function onLightingChange(preset: string)
    -- Adjust wind volume by time of day
    local windVol = preset == "Night" and 0.04
        or preset == "Sunset" and 0.06
        or 0.08
    local wind = workspace:FindFirstChild("WindAmbient") :: Sound?
    if wind then
        SoundUtil.tweenVolume(wind, windVol, 3)
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function AmbientSystem.init()
    -- Bird container
    _birdFolder       = Instance.new("Folder")
    _birdFolder.Name  = "Birds"
    _birdFolder.Parent = workspace

    task.spawn(startBirdLoop)
    startWindSound()

    -- Listen for lighting changes
    local Remotes  = ReplicatedStorage:WaitForChild("Remotes", 15)
    local Events   = Remotes:WaitForChild("Events", 10)
    local lightRE  = Events:WaitForChild(Enums.RemoteEvent.LightingPresetSync, 10) :: RemoteEvent

    lightRE.OnClientEvent:Connect(onLightingChange)

    print("[AmbientSystem] Initialised.")
end

return AmbientSystem
