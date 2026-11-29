--[[
    CrowdSystem.client.lua
    ══════════════════════════════════════════════════════════════════
    Phase 3: Dynamic crowd reaction system.

    WHY THIS MODULE EXISTS:
      Simulates an engaged crowd by spawning burst particle effects
      and triggering SoundSystem calls in response to game events.
      Keeps the visual/audio crowd feedback separated from UI and
      score logic for clean single-responsibility architecture.

    HOW IT CONNECTS:
      SignalBus "CrowdReact" → CrowdSystem.react(reactionType)
      MatchController fires SignalBus:Fire(Enums.Signal.CrowdReact, type)
      on every BallResult, Wicket, InningsBreak, and MatchEnded event.

    EFFECTS:
      SmallCheer   — small gold sparkles, light cheer sound
      BigCheer     — large multi-color burst, big cheer sound
      Groan        — dark particles, groan sound
      Applause     — gold confetti cascade
      WicketGroan  — red-tinted particles, groan + wicket sound
      Victory      — fireworks explosion, victory music

    Location in Studio: StarterPlayer > StarterPlayerScripts > Systems > CrowdSystem
    Type: ModuleScript (required by MatchController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

-- SoundSystem is required lazily to avoid circular init ordering
local _soundSystem = nil
local function getSounds()
    if not _soundSystem then
        _soundSystem = require(script.Parent:WaitForChild("SoundSystem"))
    end
    return _soundSystem
end

local CrowdSystem = {}

-- ─── Particle Burst Factory ───────────────────────────────────────────────────
-- Creates an ephemeral Part with a ParticleEmitter at screen-centre equivalent
-- (uses a ScreenGui-anchored BillboardGui approach via a world anchor).

local _crowdAnchor: Part?

local function ensureAnchor(): Part
    if _crowdAnchor and _crowdAnchor.Parent then return _crowdAnchor end
    local p = Instance.new("Part")
    p.Name       = "HCA_CrowdAnchor"
    p.Anchored   = true
    p.CanCollide = false
    p.Transparency = 1
    p.Size       = Vector3.new(1, 1, 1)
    p.Position   = Vector3.new(0, 30, 0)  -- High above pitch — visible from any camera
    p.Parent     = workspace
    _crowdAnchor = p
    return p
end

local function spawnBurst(colors: {Color3}, count: number, speed: number, lifetime: number)
    local anchor = ensureAnchor()

    local pe = Instance.new("ParticleEmitter")
    pe.Rate          = 0  -- We'll Emit() manually
    pe.SpreadAngle   = Vector2.new(180, 180)
    pe.Speed         = NumberRange.new(speed * 0.5, speed)
    pe.Lifetime      = NumberRange.new(lifetime * 0.5, lifetime)
    pe.Size          = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.8),
        NumberSequenceKeypoint.new(0.5, 0.4),
        NumberSequenceKeypoint.new(1, 0),
    })
    pe.Transparency  = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.7, 0.4),
        NumberSequenceKeypoint.new(1, 1),
    })
    pe.LightEmission = 0.6
    pe.RotSpeed      = NumberRange.new(-180, 180)
    pe.Rotation      = NumberRange.new(0, 360)

    -- Build colour sequence from provided colors
    if #colors == 1 then
        pe.Color = ColorSequence.new(colors[1])
    else
        local keys = {}
        for i, c in ipairs(colors) do
            keys[i] = ColorSequenceKeypoint.new((i - 1) / math.max(1, #colors - 1), c)
        end
        pe.Color = ColorSequence.new(keys)
    end

    pe.Parent = anchor
    pe:Emit(count)

    -- Clean up after lifetime
    task.delay(lifetime + 0.5, function()
        if pe and pe.Parent then pe:Destroy() end
    end)
end

-- ─── Confetti Factory (for Applause / Victory) ────────────────────────────────
local function spawnConfetti()
    local colors = {
        Color3.fromRGB(255, 215,   0),  -- Gold
        Color3.fromRGB(255, 80,   80),  -- Red
        Color3.fromRGB(80,  180, 255),  -- Blue
        Color3.fromRGB(100, 240, 120),  -- Green
        Color3.fromRGB(255, 255, 255),  -- White
    }

    local anchor = ensureAnchor()

    for i = 1, 5 do
        task.delay((i - 1) * 0.15, function()
            spawnBurst(
                { colors[i] or colors[1] },
                25,
                22,
                2.5
            )
        end)
    end
end

-- ─── Fireworks Factory ────────────────────────────────────────────────────────
local function spawnFireworks()
    local fireColors = {
        { Color3.fromRGB(255, 220, 0), Color3.fromRGB(255, 140, 0) },
        { Color3.fromRGB(80, 200, 255), Color3.fromRGB(200, 100, 255) },
        { Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 200, 80) },
    }
    for burst = 1, 6 do
        task.delay(burst * 0.35, function()
            local colSet = fireColors[(burst % #fireColors) + 1]
            spawnBurst(colSet, 40, 30, 3.0)
        end)
    end
end

-- ─── Reaction Definitions ─────────────────────────────────────────────────────

local REACTIONS: { [string]: () -> () } = {
    [Enums.CrowdReaction.SmallCheer] = function()
        spawnBurst({ Color3.fromRGB(255, 215, 0) }, 12, 12, 1.5)
        getSounds().play("Whistle")
    end,

    [Enums.CrowdReaction.BigCheer] = function()
        spawnBurst(
            { Color3.fromRGB(255, 215, 0), Color3.fromRGB(100, 240, 120), Color3.fromRGB(80, 160, 255) },
            35, 20, 2.0
        )
        getSounds().play("CrowdBigCheer")
    end,

    [Enums.CrowdReaction.Groan] = function()
        spawnBurst({ Color3.fromRGB(100, 100, 120) }, 8, 6, 1.2)
        getSounds().play("CrowdGroan")
    end,

    [Enums.CrowdReaction.Applause] = function()
        spawnConfetti()
        getSounds().play("CrowdCheer")
    end,

    [Enums.CrowdReaction.WicketGroan] = function()
        spawnBurst(
            { Color3.fromRGB(200, 50, 50), Color3.fromRGB(80, 80, 100) },
            20, 15, 2.0
        )
        getSounds().play("Wicket")
        getSounds().play("CrowdGroan")
    end,

    [Enums.CrowdReaction.Victory] = function()
        spawnFireworks()
        getSounds().stopLoop("CrowdCheer")
        getSounds().play("Victory")
        getSounds().play("Fireworks")
    end,
}

-- ─── Public API ───────────────────────────────────────────────────────────────
function CrowdSystem.init()
    -- Listen for crowd reaction signals from MatchController
    SignalBus:Connect(Enums.Signal.CrowdReact, function(reactionType: string)
        CrowdSystem.react(reactionType)
    end)
    print("[CrowdSystem] Initialised. Crowd ready to react.")
end

--- Trigger a crowd reaction by type.
---@param reactionType string  — Enums.CrowdReaction value
function CrowdSystem.react(reactionType: string)
    local fn = REACTIONS[reactionType]
    if fn then
        task.spawn(fn)
    end
end

return CrowdSystem
