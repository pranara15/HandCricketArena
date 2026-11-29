--[[
    TweenUtil.lua
    ══════════════════════════════════════════════════════════════════
    Standardised tween factory with named presets.
    Keeps TweenInfo construction centralised so every animation in the
    game shares a consistent feel without scattered magic numbers.

    Location in Studio: ReplicatedStorage > Shared > Utilities > TweenUtil
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local TweenService = game:GetService("TweenService")

local TweenUtil = {}

-- ─── Named Presets ────────────────────────────────────────────────────────────
local PRESETS: { [string]: TweenInfo } = {
    -- Fast, bouncy UI pops (buttons, badges) — Back gives spring-like overshoot
    Spring  = TweenInfo.new(0.32, Enum.EasingStyle.Back,    Enum.EasingDirection.Out),
    -- Smooth directional UI slides
    Smooth  = TweenInfo.new(0.38, Enum.EasingStyle.Quad,    Enum.EasingDirection.Out),
    -- Elastic bounce for attention elements (new items, rewards)
    Elastic = TweenInfo.new(0.50, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out),
    -- Linear for continuous / looping motion
    Linear  = TweenInfo.new(1.00, Enum.EasingStyle.Linear,  Enum.EasingDirection.InOut),
    -- Slow atmospheric fades
    Fade    = TweenInfo.new(1.50, Enum.EasingStyle.Sine,    Enum.EasingDirection.InOut),
    -- Cinematic camera moves
    Camera  = TweenInfo.new(0.90, Enum.EasingStyle.Cubic,   Enum.EasingDirection.InOut),
    -- Lighting transitions
    Lighting = TweenInfo.new(3.00, Enum.EasingStyle.Sine,   Enum.EasingDirection.InOut),
}

-- ─── Core API ─────────────────────────────────────────────────────────────────

--- Create and PLAY a tween. Returns the Tween object.
---@param instance Instance        — the object to tween
---@param preset   string          — preset name (see PRESETS above)
---@param goals    table           — {PropertyName = TargetValue}
---@param timeOverride number?     — optional time in seconds to override preset
---@return Tween
function TweenUtil.play(
    instance:      Instance,
    preset:        string,
    goals:         { [string]: any },
    timeOverride:  number?
): Tween
    local info = PRESETS[preset] or PRESETS.Smooth
    if timeOverride then
        info = TweenInfo.new(
            timeOverride,
            info.EasingStyle,
            info.EasingDirection,
            info.RepeatCount,
            info.Reverses,
            info.DelayTime
        )
    end
    local safeGoals = {}
    for prop, val in pairs(goals) do
        local ok = pcall(function()
            return (instance :: any)[prop]
        end)
        if ok then
            safeGoals[prop] = val
        end
    end

    local ok, tween = pcall(function()
        return TweenService:Create(instance, info, safeGoals)
    end)
    if ok and tween then
        tween:Play()
        return tween
    else
        -- Fallback dummy object if tween creation fails
        return ({
            Play = function() end,
            Cancel = function() end,
            Pause = function() end,
            Completed = Instance.new("BindableEvent").Event,
        } :: any)
    end
end

--- Play a tween and yield until it finishes.
function TweenUtil.playAndWait(
    instance:     Instance,
    preset:       string,
    goals:        { [string]: any },
    timeOverride: number?
)
    local tween = TweenUtil.play(instance, preset, goals, timeOverride)
    tween.Completed:Wait()
end

--- Create a repeating pulse on a single numeric property (e.g. transparency).
---@param instance  Instance
---@param property  string    e.g. "BackgroundTransparency"
---@param from      number
---@param to        number
---@param period    number    full cycle duration in seconds
---@return Tween
function TweenUtil.pulse(
    instance: Instance,
    property: string,
    from:     number,
    to:       number,
    period:   number
): Tween
    local half = period / 2
    local info = TweenInfo.new(half, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
    -- Assign starting value — use local alias to avoid ambiguous-syntax error
    local inst: any = instance
    inst[property] = from
    local goals = {}; goals[property] = to
    local tween = TweenService:Create(instance, info, goals)
    tween:Play()
    return tween
end

--- Fade a Sound in from 0 to `targetVolume` over `duration` seconds.
function TweenUtil.fadeInSound(sound: Sound, targetVolume: number, duration: number)
    sound.Volume = 0
    sound:Play()
    TweenService:Create(
        sound,
        TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
        { Volume = targetVolume }
    ):Play()
end

--- Fade a Sound out then stop it.
function TweenUtil.fadeOutSound(sound: Sound, duration: number)
    local tween = TweenService:Create(
        sound,
        TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
        { Volume = 0 }
    )
    tween:Play()
    tween.Completed:Connect(function()
        if sound and sound.Parent then
            sound:Stop()
        end
    end)
end

--- Shake a GuiObject horizontally (for invalid actions).
---@param guiObj GuiObject
---@param intensity number  pixels of offset (default 8)
function TweenUtil.shake(guiObj: GuiObject, intensity: number?)
    intensity = intensity or 8
    local origin = guiObj.Position
    local function offset(dx: number)
        return UDim2.new(
            origin.X.Scale,
            origin.X.Offset + dx,
            origin.Y.Scale,
            origin.Y.Offset
        )
    end
    local seq = { intensity, -intensity, intensity * 0.6, -intensity * 0.6, 0 }
    local function step(i: number)
        if i > #seq then return end
        TweenUtil.play(guiObj, "Spring", { Position = offset(seq[i]) }, 0.06)
        task.delay(0.07, function()
            step(i + 1)
        end)
    end
    step(1)
end

return TweenUtil
