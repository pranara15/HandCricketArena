--[[
    EmoteController.client.lua
    ══════════════════════════════════════════════════════════════════
    Client Emote Controller for Hand Cricket Arena.
    Press E to trigger the equipped emote.
    ══════════════════════════════════════════════════════════════════
--]]

local Players           = game:GetService("Players")
local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local emoteConfigModule = ReplicatedStorage:WaitForChild("EmoteConfig", 10)
if not emoteConfigModule then
    warn("[EmoteController] EmoteConfig module not found directly in ReplicatedStorage")
    return
end
local EmoteConfig = require(emoteConfigModule)

local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
local events  = remotes and remotes:WaitForChild("Events", 10)
local playEmoteEvent = events and events:WaitForChild("PlayEmote", 10)

local localPlayer = Players.LocalPlayer
local equippedEmoteKey = (EmoteConfig.DefaultEmoteId or "wave")

local currentTrack = nil
local debounce = false

local function playEmoteOnCharacter(character, emoteKey)
    local emotesMap = EmoteConfig.Emotes or EmoteConfig.EMOTES or {}
    local emoteData = emotesMap[emoteKey]
    if not emoteData then return end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end

    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then return end

    if currentTrack and currentTrack.IsPlaying then
        currentTrack:Stop()
    end

    local animId = emoteData.AnimationId
    if not animId or animId == 0 or animId == "0" or animId == "" then
        -- Placeholder or no animation asset ID yet
        return
    end

    local animation = Instance.new("Animation")
    if typeof(animId) == "number" then
        animation.AnimationId = "rbxassetid://" .. tostring(animId)
    else
        animation.AnimationId = tostring(animId)
    end

    local ok, track = pcall(function()
        return animator:LoadAnimation(animation)
    end)

    if ok and track then
        currentTrack = track
        track:Play()
    end
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.E then
        if debounce then return end
        debounce = true

        local character = localPlayer.Character
        if character then
            playEmoteOnCharacter(character, equippedEmoteKey)
            if playEmoteEvent then
                playEmoteEvent:FireServer(equippedEmoteKey)
            end
        end

        task.delay(1.5, function()
            debounce = false
        end)
    end
end)

if playEmoteEvent then
    playEmoteEvent.OnClientEvent:Connect(function(player, emoteKey)
        if player and player ~= localPlayer and player.Character then
            playEmoteOnCharacter(player.Character, emoteKey)
        end
    end)
end
