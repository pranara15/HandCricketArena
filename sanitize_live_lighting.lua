--[[
    sanitize_live_lighting.lua
    ══════════════════════════════════════════════════════════════════
    Run this script in the Roblox Studio Command Bar to INSTANTLY
    recalibrate all lighting, remove blinding neon glare, and tone down
    all world lights in real-time.
    ══════════════════════════════════════════════════════════════════
--]]

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

-- 1. Calibrate Lighting properties
Lighting.Brightness = 0.85
Lighting.Ambient = Color3.fromRGB(60, 65, 75)
Lighting.OutdoorAmbient = Color3.fromRGB(85, 95, 110)
Lighting.ExposureCompensation = -0.15
Lighting.EnvironmentDiffuseScale = 0.4
Lighting.EnvironmentSpecularScale = 0.4

-- 2. Post-Processing
local bloom = Lighting:FindFirstChildWhichIsA("BloomEffect")
if not bloom then
    bloom = Instance.new("BloomEffect", Lighting)
end
bloom.Intensity = 0.02
bloom.Size = 6
bloom.Threshold = 3.5

local sunRays = Lighting:FindFirstChildWhichIsA("SunRaysEffect")
if not sunRays then
    sunRays = Instance.new("SunRaysEffect", Lighting)
end
sunRays.Intensity = 0.01
sunRays.Spread = 0.2

local atmosphere = Lighting:FindFirstChildWhichIsA("Atmosphere")
if not atmosphere then
    atmosphere = Instance.new("Atmosphere", Lighting)
end
atmosphere.Density = 0.20
atmosphere.Glare = 0.0
atmosphere.Haze = 0.0

-- 3. Sanitize all Workspace lights and Neon glare parts
local sanitizedLights = 0
local sanitizedMaterials = 0

for _, desc in ipairs(Workspace:GetDescendants()) do
    if desc:IsA("PointLight") then
        if desc.Brightness > 0.25 then
            desc.Brightness = math.clamp(desc.Brightness * 0.08, 0.05, 0.22)
            sanitizedLights = sanitizedLights + 1
        end
        if desc.Range > 18 then
            desc.Range = 14
        end
    elseif desc:IsA("SpotLight") then
        if desc.Brightness > 0.35 then
            desc.Brightness = math.clamp(desc.Brightness * 0.15, 0.08, 0.25)
            sanitizedLights = sanitizedLights + 1
        end
    elseif desc:IsA("BasePart") then
        local n = desc.Name:lower()
        if desc.Material == Enum.Material.Neon then
            if n:find("globe") or n:find("lamp") or n:find("rim") or n:find("neon") or n:find("bar") or n:find("hub") or n:find("arrow") or n:find("beacon") or n:find("light") or n:find("pillar") then
                desc.Material = Enum.Material.SmoothPlastic
                desc.Transparency = 0.0
                sanitizedMaterials = sanitizedMaterials + 1
            end
        end
    elseif desc:IsA("Fire") then
        if desc.Size > 2 then
            desc.Size = 1.6
            desc.Heat = 2.5
        end
    elseif desc:IsA("ParticleEmitter") then
        if desc.LightEmission > 0.5 then
            desc.LightEmission = 0.4
        end
    end
end

print(string.format("[SanitizeLiveLighting] Complete! Recalibrated %d lights and %d neon objects to eliminate glare.", sanitizedLights, sanitizedMaterials))
