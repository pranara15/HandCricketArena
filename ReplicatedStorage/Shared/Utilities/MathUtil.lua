--[[
    MathUtil.lua
    ══════════════════════════════════════════════════════════════════
    Arithmetic helpers and formatters used across client and server.

    Location in Studio: ReplicatedStorage > Shared > Utilities > MathUtil
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local MathUtil = {}

--- Linear interpolation between a and b at factor t (0–1).
function MathUtil.lerp(a: number, b: number, t: number): number
    return a + (b - a) * t
end

--- Clamp a value between min and max (inclusive).
function MathUtil.clamp(value: number, min: number, max: number): number
    return math.max(min, math.min(max, value))
end

--- Round to nearest integer, or to `decimals` decimal places.
function MathUtil.round(value: number, decimals: number?): number
    if decimals then
        local factor = 10 ^ decimals
        return math.floor(value * factor + 0.5) / factor
    end
    return math.floor(value + 0.5)
end

--- Map a value from [inMin, inMax] to [outMin, outMax].
function MathUtil.map(
    value:  number,
    inMin:  number,
    inMax:  number,
    outMin: number,
    outMax: number
): number
    return outMin + (outMax - outMin) * ((value - inMin) / (inMax - inMin))
end

--- Random float in [a, b].
function MathUtil.randomFloat(a: number, b: number): number
    return a + math.random() * (b - a)
end

--- Format a large integer with K / M / B suffix.
--- Examples:  1500 → "1.5K"  |  2_500_000 → "2.5M"
function MathUtil.formatNumber(n: number): string
    if n >= 1e9 then
        return string.format("%.1fB", n / 1e9)
    elseif n >= 1e6 then
        return string.format("%.1fM", n / 1e6)
    elseif n >= 1e3 then
        return string.format("%.1fK", n / 1e3)
    end
    return tostring(math.floor(n))
end

--- Format seconds as "MM:SS" string.
function MathUtil.formatTime(seconds: number): string
    local s = math.floor(seconds)
    return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end

--- Returns a smooth oscillating value in [-1, 1] using sine.
---@param t      number  time (e.g. os.clock())
---@param period number  full-cycle duration in seconds
---@param phase  number? optional phase offset in radians
function MathUtil.sine(t: number, period: number, phase: number?): number
    return math.sin((t / period) * math.pi * 2 + (phase or 0))
end

--- Normalise an angle to [-180, 180] degrees.
function MathUtil.normaliseAngle(angle: number): number
    angle = angle % 360
    if angle > 180 then angle -= 360 end
    return angle
end

return MathUtil
