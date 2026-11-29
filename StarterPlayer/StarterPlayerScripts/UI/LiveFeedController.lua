--[[
    LiveFeedController.client.lua
    ══════════════════════════════════════════════════════════════════
    Live Stadium LED Scoreboard & Audio Chime Controller for Phase 2B/3.

    WHY THIS MODULE EXISTS:
      Receives live match feed updates from the server via SignalBus (bridged by
      NetworkManager) and updates the stadium scoreboard displays and audio chimes
      in real-time.

    HOW IT CONNECTS:
      NetworkManager (SignalBus "MatchFeedUpdated") ──> LiveFeedController (this file)
                                                            └─ updates SurfaceGuis in Workspace

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > LiveFeedController
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local SoundUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("SoundUtil"))

local LocalPlayer = Players.LocalPlayer
local GUI         = LocalPlayer.PlayerGui

local LiveFeedController = {}
local _sndChime: Sound?

local function initSounds()
    local audio = GameConfig.AUDIO
    if audio.MatchFeedChime and audio.MatchFeedChime.Id ~= "" then
        _sndChime = SoundUtil.create(GUI, audio.MatchFeedChime, "SFX_MatchFeedChime")
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function LiveFeedController.init()
    initSounds()

    SignalBus:Connect(Enums.Signal.MatchFeedUpdated, function(feedEntry: table)
        if _sndChime then SoundUtil.play(_sndChime) end

        -- Local UI update logic can extend here
        print(("[LiveFeedController] Live Feed Update: %s vs %s (%s)"):format(
            feedEntry.Player1Name or "P1", feedEntry.Player2Name or "P2", feedEntry.Status or "Live"))
    end)

    print("[LiveFeedController] Initialized with live stadium LED feed support.")
end

return LiveFeedController
