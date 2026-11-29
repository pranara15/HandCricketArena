--[[
    SoundUtil.lua
    ══════════════════════════════════════════════════════════════════
    Convenient sound management helpers.
    All inline Sound manipulation is done through this module so there
    are no magic numbers or duplicated audio logic elsewhere.

    Location in Studio: ReplicatedStorage > Shared > Utilities > SoundUtil
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local TweenService = game:GetService("TweenService")

local SoundUtil = {}

-- ─── Type Alias for Audio Config ──────────────────────────────────────────────
-- config = { Id: string, Volume: number?, Looped: boolean?,
--            RollOffMaxDistance: number?, RollOffMinDistance: number? }

--- Create a Sound parented to `parent` from a GameConfig.AUDIO entry.
---@param parent Instance
---@param config table
---@param name   string?
---@return Sound
function SoundUtil.create(parent: Instance, config: { [string]: any }, name: string?): Sound
    local s          = Instance.new("Sound")
    s.SoundId        = config.Id
    s.Volume         = config.Volume                 or 0.5
    s.Looped         = config.Looped                 or false
    s.RollOffMaxDistance = config.RollOffMaxDistance or 80
    s.RollOffMinDistance = config.RollOffMinDistance or 10
    if name then s.Name = name end
    s.Parent = parent
    return s
end

function SoundUtil.play(sound: Sound, fadeTime: number?)
    local sName = (sound.Name or ""):lower()
    local isMusic = sName:find("music") or sName:find("bgm") or sName:find("bg")
    if isMusic and _G.__MusicMuted then
        sound.Volume = 0
        return
    end
    if not isMusic and _G.__SFXMuted then
        sound.Volume = 0
        return
    end

    if fadeTime and fadeTime > 0 then
        local targetVol = sound.Volume
        sound.Volume = 0
        sound:Play()
        TweenService:Create(
            sound,
            TweenInfo.new(fadeTime, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
            { Volume = targetVol }
        ):Play()
    else
        sound:Play()
    end
end

--- Stop a sound, optionally fading it out first.
---@param sound    Sound
---@param fadeTime number?
function SoundUtil.stop(sound: Sound, fadeTime: number?)
    if fadeTime and fadeTime > 0 then
        local tween = TweenService:Create(
            sound,
            TweenInfo.new(fadeTime, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
            { Volume = 0 }
        )
        tween:Play()
        tween.Completed:Connect(function()
            if sound and sound.Parent then
                sound:Stop()
            end
        end)
    else
        sound:Stop()
    end
end

--- Instantly set volume (no tween).
function SoundUtil.setVolume(sound: Sound, volume: number)
    sound.Volume = volume
end

--- Smoothly transition volume.
---@param sound    Sound
---@param volume   number
---@param duration number
function SoundUtil.tweenVolume(sound: Sound, volume: number, duration: number)
    TweenService:Create(
        sound,
        TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
        { Volume = volume }
    ):Play()
end

--- Returns true if the sound is currently playing.
function SoundUtil.isPlaying(sound: Sound): boolean
    return sound.IsPlaying
end

return SoundUtil
