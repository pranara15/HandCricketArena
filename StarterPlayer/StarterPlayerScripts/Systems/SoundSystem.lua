--[[
    SoundSystem.client.lua
    ══════════════════════════════════════════════════════════════════
    Phase 3: Central match audio framework.

    WHY THIS MODULE EXISTS:
      Provides a clean API for playing match sounds without scattering
      Sound instances across every UI controller. All Sound instances
      are created once in a SoundGroup under the LocalPlayer's
      PlayerScripts so they survive match UI rebuilds.

    AUDIO SOURCES:
      All IDs come from GameConfig.MATCH_AUDIO so they can be changed
      without touching this file. If Id is empty or 0, the sound is
      silently skipped.

    SOUNDS MANAGED:
      BatHit, Wicket, CrowdCheer (looped ambient), CrowdBigCheer,
      CrowdGroan, Whistle, CoinFlip, CountdownBeep, FinalBeep,
      Victory, Defeat, MilestoneRun, BallThrow, Fireworks, Ambient

    Location in Studio: StarterPlayer > StarterPlayerScripts > Systems > SoundSystem
    Type: ModuleScript (required by MatchController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService      = game:GetService("SoundService")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local TweenUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))

local LocalPlayer = Players.LocalPlayer

local SoundSystem = {}
local _sounds: { [string]: Sound } = {}
local _initialized = false

-- ─── Helpers ──────────────────────────────────────────────────────────────────
local function makeSound(name: string, cfg: { Id: string, Volume: number, Looped: boolean? }): Sound?
    if not cfg.Id or cfg.Id == "" then return nil end
    local snd       = Instance.new("Sound")
    snd.Name        = "HCA_" .. name
    snd.SoundId     = cfg.Id
    snd.Volume      = cfg.Volume or 0.5
    snd.RollOffMaxDistance = 0   -- UI sound, no distance rolloff
    if cfg.Looped then snd.Looped = true end
    snd.Parent      = SoundService
    return snd
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function SoundSystem.init()
    if _initialized then return end
    _initialized = true

    local cfg = GameConfig.MATCH_AUDIO
    for name, soundCfg in pairs(cfg) do
        local snd = makeSound(name, soundCfg)
        if snd then
            _sounds[name] = snd
        end
    end

    local loadedCount = 0
    for _ in pairs(_sounds) do
        loadedCount += 1
    end
    print("[SoundSystem] Match audio initialized. Sounds loaded:", loadedCount)
end

--- Play a one-shot sound by name
---@param name string  — key in GameConfig.MATCH_AUDIO
function SoundSystem.play(name: string)
    if _G.__SFXMuted then return end
    local snd = _sounds[name]
    if not snd then return end
    if snd.IsPlaying then snd:Stop() end
    snd:Play()
end

--- Start a looped background sound (fades in)
---@param name     string
---@param fadeDur  number?  — fade duration in seconds
function SoundSystem.startLoop(name: string, fadeDur: number?)
    if _G.__SFXMuted then return end
    local snd = _sounds[name]
    if not snd or not snd.Looped then return end
    if snd.IsPlaying then return end
    TweenUtil.fadeInSound(snd, snd.Volume, fadeDur or 1.0)
end

--- Stop a looped sound (fades out)
---@param name    string
---@param fadeDur number?
function SoundSystem.stopLoop(name: string, fadeDur: number?)
    local snd = _sounds[name]
    if not snd or not snd.IsPlaying then return end
    TweenUtil.fadeOutSound(snd, fadeDur or 1.0)
end

--- Stop ALL sounds (called on match end / cleanup)
function SoundSystem.stopAll()
    for _, snd in pairs(_sounds) do
        if snd.IsPlaying then
            snd:Stop()
        end
    end
end

return SoundSystem
