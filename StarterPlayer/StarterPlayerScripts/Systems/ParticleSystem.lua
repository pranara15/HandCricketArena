--[[
    ParticleSystem.client.lua
    ══════════════════════════════════════════════════════════════════
    Manages client-side particle effect adjustments and enhancements.

    Responsibilities:
      • Adjusts fountain ParticleEmitter rate based on camera distance
        (LOD optimisation — reduces rate when player is far away)
      • Adds floating sparkle particles around the golden ball fountain
      • Adds subtle star/sparkle particles on queue terminal neon parts
      • Adjusts particle rates based on time-of-day preset

    All particles are added to existing Parts in the Workspace (built by
    CentralPlazaBuilder and QueueAreaBuilder) — this script should run
    AFTER the lobby world is fully constructed (guaranteed by requiring
    it last in LobbyController's init chain).

    Location in Studio: StarterPlayer > StarterPlayerScripts > Systems > ParticleSystem
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local MathUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("MathUtil"))

local LocalPlayer = Players.LocalPlayer

local ParticleSystem = {}

-- ─── Helper: add a sparkle emitter to a part ─────────────────────────────────
local function addSparkle(target: BasePart, rate: number, color: Color3, size: number?, lifetime: number?)
    -- Don't double-add
    for _, child in ipairs(target:GetChildren()) do
        if child:IsA("ParticleEmitter") and child.Name == "HCA_Sparkle" then
            return child :: ParticleEmitter
        end
    end

    local pe               = Instance.new("ParticleEmitter")
    pe.Name                = "HCA_Sparkle"
    pe.Texture             = "rbxassetid://6404953481"  -- small white dot
    pe.Rate                = rate
    pe.SpreadAngle         = Vector2.new(180, 180)
    pe.Speed               = NumberRange.new(0.2, 0.8)
    pe.Lifetime            = NumberRange.new(lifetime or 1, (lifetime or 1) * 2)
    pe.Size                = NumberSequence.new({
        NumberSequenceKeypoint.new(0, size or 0.15),
        NumberSequenceKeypoint.new(0.5, (size or 0.15) * 1.3),
        NumberSequenceKeypoint.new(1, 0),
    })
    pe.Transparency        = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.2),
        NumberSequenceKeypoint.new(0.6, 0.5),
        NumberSequenceKeypoint.new(1, 1),
    })
    pe.LightEmission       = 0.8
    pe.Color               = ColorSequence.new(color)
    pe.RotSpeed            = NumberRange.new(-90, 90)
    pe.Rotation            = NumberRange.new(0, 360)
    pe.Parent              = target
    return pe
end

-- ─── LOD: adjust fountain emitter rate by camera distance ─────────────────────
local function startFountainLOD()
    local fountainBall: Part? = nil
    task.spawn(function()
        -- Wait for lobby to be built
        task.wait(5)
        local lobby = workspace:WaitForChild("Lobby", 30)
        local plaza = lobby and lobby:FindFirstChild("CentralPlaza")
        fountainBall = plaza and plaza:FindFirstChild("FountainBall") :: Part?
    end)

    RunService.Heartbeat:Connect(function()
        if not fountainBall then return end
        local char = LocalPlayer.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
        if not hrp then return end

        local dist = (hrp.Position - fountainBall.Position).Magnitude
        local rate = MathUtil.clamp(MathUtil.map(dist, 10, 80, 60, 8), 5, 60)

        local waterTop = fountainBall.Parent and fountainBall.Parent:FindFirstChild("FountainWaterTop") :: Part?
        if waterTop then
            local pe = waterTop:FindFirstChildOfClass("ParticleEmitter")
            if pe then pe.Rate = rate end
        end
    end)
end

-- ─── Add sparkles to fountain ball ───────────────────────────────────────────
local function addFountainSparkles()
    task.spawn(function()
        task.wait(6)
        local lobby = workspace:WaitForChild("Lobby", 30)
        if not lobby then return end
        local plaza = lobby:FindFirstChild("CentralPlaza")
        if not plaza then return end
        local ball  = plaza:FindFirstChild("FountainBall") :: BasePart?
        if ball then
            addSparkle(ball, 18, Color3.fromRGB(255, 220, 60), 0.22, 1.5)
        end
    end)
end

-- ─── Queue terminal sparkles ──────────────────────────────────────────────────
local function addQueueSparkles()
    task.spawn(function()
        task.wait(7)
        local lobby = workspace:WaitForChild("Lobby", 30)
        if not lobby then return end
        local queueFolder = lobby:FindFirstChild("QueueArea")
        if not queueFolder then return end

        local colors = {
            Color3.fromRGB(100, 255, 140),
            Color3.fromRGB(130, 190, 255),
            Color3.fromRGB(255, 140, 80),
        }
        for i, stationCfg in ipairs({
            { name = "CasualSign",      color = colors[1] },
            { name = "RankedSign",      color = colors[2] },
            { name = "TournamentSign",  color = colors[3] },
        }) do
            local sign = queueFolder:FindFirstChild(stationCfg.name) :: BasePart?
            if sign then
                addSparkle(sign, 6, stationCfg.color, 0.15, 1.2)
            end
        end
    end)
end

-- ─── Floating ambient dust particles in the plaza ────────────────────────────
local function addPlazaDust()
    task.spawn(function()
        task.wait(6)
        local lobby = workspace:WaitForChild("Lobby", 30)
        if not lobby then return end
        local plaza = lobby:FindFirstChild("CentralPlaza")
        if not plaza then return end
        local floor = plaza:FindFirstChild("PlazaFloor") :: BasePart?
        if floor then
            addSparkle(floor, 4, Color3.fromRGB(255, 240, 200), 0.1, 3.0)
        end
    end)
end

-- ─── Lighting-based rate adjustments ─────────────────────────────────────────
local function onLightingChange(preset: string)
    -- Night: reduce sparkle rates to preserve atmosphere
    -- Day: restore to normal
    task.spawn(function()
        task.wait(1)
        local lobby = workspace:FindFirstChild("Lobby")
        if not lobby then return end

        local factor = preset == "Night" and 0.4 or preset == "Sunset" and 0.7 or 1.0

        local function adjustEmitters(folder)
            for _, child in ipairs(folder:GetDescendants()) do
                if child:IsA("ParticleEmitter") and child.Name == "HCA_Sparkle" then
                    child.Rate = child.Rate * factor
                end
            end
        end
        adjustEmitters(lobby)
    end)
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function ParticleSystem.init()
    startFountainLOD()
    addFountainSparkles()
    addQueueSparkles()
    addPlazaDust()

    local Remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
    local Events  = Remotes:WaitForChild("Events", 10)
    local lightRE = Events:WaitForChild(Enums.RemoteEvent.LightingPresetSync, 10) :: RemoteEvent
    lightRE.OnClientEvent:Connect(onLightingChange)

    print("[ParticleSystem] Initialised.")
end

return ParticleSystem
