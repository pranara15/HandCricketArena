local root = game:GetService("ReplicatedStorage")
local folders = {"Shared", "Utilities"}
local curr = root
for _, fName in ipairs(folders) do
    local f = curr:FindFirstChild(fName)
    if not f then
        f = Instance.new("Folder")
        f.Name = fName
        f.Parent = curr
    end
    curr = f
end

local targetName = "SoundUtil"
local className = "ModuleScript"
local obj = curr:FindFirstChild(targetName)
if not obj then
    obj = Instance.new(className)
    obj.Name = targetName
    obj.Parent = curr
end

local src = game:GetService("HttpService"):JSONDecode("--[[\n    SoundUtil.lua\n    \u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\n    Convenient sound management helpers.\n    All inline Sound manipulation is done through this module so there\n    are no magic numbers or duplicated audio logic elsewhere.\n\n    Location in Studio: ReplicatedStorage > Shared > Utilities > SoundUtil\n    Type: ModuleScript\n    \u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\u2550\n--]]\n\nlocal TweenService = game:GetService(\"TweenService\")\n\nlocal SoundUtil = {}\n\n-- \u2500\u2500\u2500 Type Alias for Audio Config \u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\n-- config = { Id: string, Volume: number?, Looped: boolean?,\n--            RollOffMaxDistance: number?, RollOffMinDistance: number? }\n\n--- Create a Sound parented to `parent` from a GameConfig.AUDIO entry.\n---@param parent Instance\n---@param config table\n---@param name   string?\n---@return Sound\nfunction SoundUtil.create(parent: Instance, config: { [string]: any }, name: string?): Sound\n    local s          = Instance.new(\"Sound\")\n    s.SoundId        = config.Id\n    s.Volume         = config.Volume                 or 0.5\n    s.Looped         = config.Looped                 or false\n    s.RollOffMaxDistance = config.RollOffMaxDistance or 80\n    s.RollOffMinDistance = config.RollOffMinDistance or 10\n    if name then s.Name = name end\n    s.Parent = parent\n    return s\nend\n\nfunction SoundUtil.play(sound: Sound, fadeTime: number?)\n    local sName = (sound.Name or \"\"):lower()\n    local isMusic = sName:find(\"music\") or sName:find(\"bgm\") or sName:find(\"bg\")\n    if isMusic and _G.__MusicMuted then\n        sound.Volume = 0\n        return\n    end\n    if not isMusic and _G.__SFXMuted then\n        sound.Volume = 0\n        return\n    end\n\n    if fadeTime and fadeTime > 0 then\n        local targetVol = sound.Volume\n        sound.Volume = 0\n        sound:Play()\n        TweenService:Create(\n            sound,\n            TweenInfo.new(fadeTime, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),\n            { Volume = targetVol }\n        ):Play()\n    else\n        sound:Play()\n    end\nend\n\n--- Stop a sound, optionally fading it out first.\n---@param sound    Sound\n---@param fadeTime number?\nfunction SoundUtil.stop(sound: Sound, fadeTime: number?)\n    if fadeTime and fadeTime > 0 then\n        local tween = TweenService:Create(\n            sound,\n            TweenInfo.new(fadeTime, Enum.EasingStyle.Sine, Enum.EasingDirection.In),\n            { Volume = 0 }\n        )\n        tween:Play()\n        tween.Completed:Connect(function()\n            if sound and sound.Parent then\n                sound:Stop()\n            end\n        end)\n    else\n        sound:Stop()\n    end\nend\n\n--- Instantly set volume (no tween).\nfunction SoundUtil.setVolume(sound: Sound, volume: number)\n    sound.Volume = volume\nend\n\n--- Smoothly transition volume.\n---@param sound    Sound\n---@param volume   number\n---@param duration number\nfunction SoundUtil.tweenVolume(sound: Sound, volume: number, duration: number)\n    TweenService:Create(\n        sound,\n        TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),\n        { Volume = volume }\n    ):Play()\nend\n\n--- Returns true if the sound is currently playing.\nfunction SoundUtil.isPlaying(sound: Sound): boolean\n    return sound.IsPlaying\nend\n\nreturn SoundUtil\n")
obj.Source = src
return "[SYNC OK] " .. obj:GetFullName()
