--[[
    CameraController.client.lua
    ══════════════════════════════════════════════════════════════════
    Runs the cinematic camera fly-through when a player first joins.

    Flow:
      1. Lock camera to Scriptable mode.
      2. Move through GameConfig.CAMERA_WAYPOINTS using tweens.
      3. Re-enable the player's character camera (Custom mode).
      4. Fire SignalBus "CameraIntroComplete".

    Player movement is locked during the intro via Humanoid.WalkSpeed=0.
    Walking is re-enabled after.

    Location in Studio: StarterPlayer > StarterPlayerScripts > Controllers > CameraController
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local Players            = game:GetService("Players")
local TweenService       = game:GetService("TweenService")
local RunService         = game:GetService("RunService")
local UserInputService   = game:GetService("UserInputService")

local Shared       = ReplicatedStorage:WaitForChild("Shared")
local GameConfig   = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus    = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local Enums        = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local LocalPlayer  = Players.LocalPlayer
local Camera       = workspace.CurrentCamera

local CameraController = {}
local _introPlaying = false

-- ─── Helpers ──────────────────────────────────────────────────────────────────
local function lockPlayer()
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = 0
        hum.JumpPower = 0
    end
    -- Disable default camera input
    UserInputService.MouseBehavior = Enum.MouseBehavior.Default
end

local function unlockPlayer()
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = 16
        hum.UseJumpPower = true
        hum.JumpPower = 50
        hum.JumpHeight = 7.2
        hum.PlatformStand = false
        hum.Sit = false
    end
end

local function moveCameraToWaypoint(waypoint: { [string]: any }): ()
    local targetCF = CFrame.new(waypoint.Position, waypoint.LookAt)
    local info     = TweenInfo.new(
        waypoint.Duration,
        Enum.EasingStyle.Cubic,
        Enum.EasingDirection.InOut
    )
    local tween = TweenService:Create(Camera, info, { CFrame = targetCF })
    tween:Play()
    tween.Completed:Wait()
end

local function returnToPlayer()
    -- Gradually re-focus on character
    local char  = LocalPlayer.Character
    if not char then return end
    local head  = char:FindFirstChild("Head")
    if not head then return end

    local fromCF   = Camera.CFrame
    local toCF     = CFrame.new(head.Position + Vector3.new(0, 5, 15), head.Position)
    local duration = GameConfig.CAMERA_RETURN_DURATION

    local info     = TweenInfo.new(duration, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
    local tween    = TweenService:Create(Camera, info, { CFrame = toCF })
    tween:Play()
    tween.Completed:Wait()
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function CameraController.init()
    if not GameConfig.CAMERA_INTRO_ENABLED then
        SignalBus:Fire(Enums.Signal.CameraIntroComplete)
        return
    end

    -- Wait until the character has loaded so we can lock it
    if not LocalPlayer.Character then
        LocalPlayer.CharacterAdded:Wait()
    end

    -- Give the server a moment to finish building before the camera flies
    task.wait(1.5)

    _introPlaying = true
    Camera.CameraType = Enum.CameraType.Scriptable

    lockPlayer()

    -- Fly through each waypoint sequentially
    for _, waypoint in ipairs(GameConfig.CAMERA_WAYPOINTS) do
        if not _introPlaying then break end
        moveCameraToWaypoint(waypoint)
    end

    -- Smooth return to character
    returnToPlayer()

    -- Hand camera back to Roblox default engine
    Camera.CameraType = Enum.CameraType.Custom
    unlockPlayer()
    _introPlaying = false

    SignalBus:Fire(Enums.Signal.CameraIntroComplete)
    print("[CameraController] Intro complete.")
end

--- Skip the intro early (e.g. player presses Escape)
function CameraController.skipIntro()
    if not _introPlaying then return end
    _introPlaying = false
    Camera.CameraType = Enum.CameraType.Custom
    unlockPlayer()
    SignalBus:Fire(Enums.Signal.CameraIntroComplete)
end

-- Allow skipping with Escape key
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.Escape and _introPlaying then
        CameraController.skipIntro()
    end
end)

return CameraController
