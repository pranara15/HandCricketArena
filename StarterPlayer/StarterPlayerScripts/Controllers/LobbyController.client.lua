--[[
    LobbyController.client.lua
    ══════════════════════════════════════════════════════════════════
    MAIN CLIENT ENTRY POINT for Hand Cricket Arena Phase 1.

    Responsibilities:
      1. Waits for the server to finish building (Remotes present)
      2. Loads and initialises all client controllers in order:
           CameraController → cinematic intro
           InputController  → unified input
           InteractionController → proximity prompts
      3. Loads client UI systems:
           HUDController, QueueUIController, LeaderboardUIController,
           NPCBubbleController, NotificationController
      4. Loads ambient and particle systems.
      5. Fires "ClientReady" signal when complete.

    Each controller is required here so LobbyController is the single
    authoritative initialisation point. Controllers must NOT depend on
    each other at require-time — use SignalBus for cross-controller
    communication.

    Location in Studio: StarterPlayer > StarterPlayerScripts > Controllers > LobbyController
    Type: LocalScript
    ══════════════════════════════════════════════════════════════════
--]]

-- ─── Services ─────────────────────────────────────────────────────────────────
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

-- ─── Shared modules ───────────────────────────────────────────────────────────
local Shared     = ReplicatedStorage:WaitForChild("Shared")
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

-- ─── Wait for Remotes ─────────────────────────────────────────────────────────
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 30)
assert(Remotes, "[LobbyController] FATAL: Remotes folder not found within 30s")

-- LobbyController lives inside StarterPlayerScripts/Controllers/
-- so script.Parent = Controllers folder, script.Parent.Parent = StarterPlayerScripts
local ControllersFolder = script.Parent                      -- Controllers/
local Scripts           = script.Parent.Parent               -- StarterPlayerScripts/
local UIFolder          = Scripts:WaitForChild("UI")
local SystemsFolder     = Scripts:WaitForChild("Systems")

-- ─── Initialise Order ─────────────────────────────────────────────────────────
-- We require and init each module sequentially so dependencies are available.

-- 1. Camera — runs cinematic intro in background without blocking other systems
local CameraController = require(ControllersFolder:WaitForChild("CameraController"))
task.spawn(function()
    CameraController.init()
end)

-- 2. Input — abstract layer for keyboard / gamepad / touch
local InputController = require(ControllersFolder:WaitForChild("InputController"))
InputController.init()

-- 3. Interaction — proximity detection + prompt display
local InteractionController = require(ControllersFolder:WaitForChild("InteractionController"))
InteractionController.init()

-- 3.5. NetworkManager — centralized remotes bridge & signal relay (Phase 2)
local NetworkManager = require(SystemsFolder:WaitForChild("NetworkManager"))
NetworkManager.init()

-- 4. GUI (must be built before UI controllers try to find frames)
local LobbyGUI = require(UIFolder:WaitForChild("LobbyGUI"))
LobbyGUI.build()

-- 5. HUD
local HUDController = require(UIFolder:WaitForChild("HUDController"))
HUDController.init()

-- 6. Queue UI
local QueueUIController = require(UIFolder:WaitForChild("QueueUIController"))
QueueUIController.init()

-- 7. Leaderboard UI
local LeaderboardUIController = require(UIFolder:WaitForChild("LeaderboardUIController"))
LeaderboardUIController.init()

-- 8. NPC speech bubbles
local NPCBubbleController = require(UIFolder:WaitForChild("NPCBubbleController"))
NPCBubbleController.init()

-- 9. Notifications
local NotificationController = require(UIFolder:WaitForChild("NotificationController"))
NotificationController.init()

-- 9.5. Loading Screen, Live Feed, and Party UI Controllers (Phase 2B/3)
local LoadingScreenController = require(UIFolder:WaitForChild("LoadingScreenController"))
LoadingScreenController.init()

local LiveFeedController = require(UIFolder:WaitForChild("LiveFeedController"))
LiveFeedController.init()

local PartyUIController = require(UIFolder:WaitForChild("PartyUIController"))
PartyUIController.init()

-- 9.6. Phase 4 Progression UI Controllers
local PlayerProfileUI = require(UIFolder:WaitForChild("PlayerProfileUI"))
PlayerProfileUI.init()

local ShopUI = require(UIFolder:WaitForChild("ShopUI"))
ShopUI.init()

local InventoryUI = require(UIFolder:WaitForChild("InventoryUI"))
InventoryUI.init()

local MatchRewardUI = require(UIFolder:WaitForChild("MatchRewardUI"))
MatchRewardUI.init()

local DailyRewardUI = require(UIFolder:WaitForChild("DailyRewardUI"))
DailyRewardUI.init()

local AchievementUI = require(UIFolder:WaitForChild("AchievementUI"))
AchievementUI.init()

local MissionUI = require(UIFolder:WaitForChild("MissionUI"))
MissionUI.init()

-- 9.7. Phase 5: Ranked UI & Team Match Controllers
local RankedUIController = require(UIFolder:WaitForChild("RankedUIController"))
RankedUIController.init()

local TeamMatchController = require(ControllersFolder:WaitForChild("TeamMatchController"))
TeamMatchController.init()

-- 9.8. Phase 6: Monetization, Robux Shop & Lucky Spin Wheel UI
local RobuxShopUI = require(UIFolder:WaitForChild("RobuxShopUI"))
RobuxShopUI.init()

local SpinWheelUI = require(UIFolder:WaitForChild("SpinWheelUI"))
SpinWheelUI.init()

local SettingsUI = require(UIFolder:WaitForChild("SettingsUI"))
SettingsUI.init()

-- 9.9. Phase 7: Social Systems — Club, Events, Hall of Fame, HUD Extension
local ClubUI = require(UIFolder:WaitForChild("ClubUI"))
local clubOverlay = ClubUI.build()

local EventUI = require(UIFolder:WaitForChild("EventUI"))
local eventOverlay = EventUI.build()

local HallOfFameUI = require(UIFolder:WaitForChild("HallOfFameUI"))
local hofOverlay = HallOfFameUI.build()

-- Build Social HUD Extension (club tag, event badge, announcement ticker, social buttons, spectate browser)
local SocialHUDExtension = require(UIFolder:WaitForChild("SocialHUDExtension"))
SocialHUDExtension.build({
    club      = function() ClubUI.show() end,
    events    = function() EventUI.show() end,
    hallofame = function() HallOfFameUI.show() end,
    spectate  = nil, -- spectate button handled internally by SocialHUDExtension
})

-- 10. Ambient (birds, wind sounds)
local AmbientSystem = require(SystemsFolder:WaitForChild("AmbientSystem"))
AmbientSystem.init()

-- 11. Particle effects
local ParticleSystem = require(SystemsFolder:WaitForChild("ParticleSystem"))
ParticleSystem.init()

-- 12. Match Controller
local MatchController = require(script.Parent:WaitForChild("MatchController"))
MatchController.init()

-- 13. Cosmetic Preview Controller (Phase 6.5.1)
local CosmeticPreviewController = require(ControllersFolder:WaitForChild("CosmeticPreviewController"))
CosmeticPreviewController.init()


-- ─── Signal ClientReady ───────────────────────────────────────────────────────
-- All systems listen for this before doing per-player work.
SignalBus:Fire(Enums.Signal.PlayerJoined, LocalPlayer)

print("[LobbyController] All client systems initialised (Phase 7: Social Systems, Clubs, Events, Hall of Fame).")
