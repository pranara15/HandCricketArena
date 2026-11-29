--[[
    MatchCameraController.client.lua
    ══════════════════════════════════════════════════════════════════
    Phase 3: Dynamic cinematic camera system for in-match play.

    HOW IT CONNECTS:
      SignalBus "MatchCameraMode" → MatchCameraController.setMode(mode)
      MatchController calls setMode() in response to game events.
      Uses the same Camera + TweenService pattern as the lobby
      CameraController to ensure consistent cinematic feel.

    MODES:
      Intro, Toss, Batting, Wicket, InningsBreak, Victory

    Each mode computes a CFrame offset from a pitch anchor point.
    The pitch anchor defaults to Vector3.zero and can be overridden
    by passing a `pitchCF` CFrame when a 3D pitch exists.

    Location in Studio: StarterPlayer > StarterPlayerScripts > Controllers > MatchCameraController
    Type: ModuleScript (required by MatchController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera

local MatchCameraController = {}

-- ─── State ────────────────────────────────────────────────────────────────────
local _currentMode:   string  = ""
local _pitchAnchor:   CFrame  = CFrame.new(0, 0.5, -310)  -- stadium pitch center (Z = -310)
local _orbitActive:   boolean = false
local _orbitConn:     RBXScriptConnection?

-- ─── Helpers ──────────────────────────────────────────────────────────────────
local function lockCamera()
    Camera.CameraType = Enum.CameraType.Scriptable
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = 0; hum.JumpPower = 0 end
    end
end

local function unlockCamera()
    Camera.CameraType = Enum.CameraType.Custom
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            Camera.CameraSubject = hum
            hum.WalkSpeed = 16
            hum.UseJumpPower = true
            hum.JumpPower = 50
            hum.JumpHeight = 7.2
            hum.PlatformStand = false
            hum.Sit = false
        end
    end
end

local function stopOrbit()
    if _orbitConn then
        _orbitConn:Disconnect()
        _orbitConn = nil
    end
    _orbitActive = false
end

local function tweenCamera(targetCF: CFrame, duration: number, style: Enum.EasingStyle?)
    local info = TweenInfo.new(
        duration,
        style or Enum.EasingStyle.Cubic,
        Enum.EasingDirection.InOut
    )
    local tween = TweenService:Create(Camera, info, { CFrame = targetCF })
    tween:Play()
    return tween
end

-- Convert a camera config entry (offset + lookOffset) into a world CFrame
local function configToCFrame(cfg: table): CFrame
    local worldPos  = _pitchAnchor.Position + cfg.Offset
    local lookAt    = _pitchAnchor.Position + cfg.LookOffset
    return CFrame.new(worldPos, lookAt)
end

-- ─── Camera Mode Transitions ──────────────────────────────────────────────────

local MODE_HANDLERS: { [string]: (extraData: table?) -> () } = {}

-- INTRO: wide angle, both player spawn positions visible
MODE_HANDLERS[Enums.MatchPhase.Intro] = function(_extra)
    lockCamera()
    local cfg = GameConfig.MATCH_CAMERAS.Intro
    tweenCamera(configToCFrame(cfg), cfg.Duration)
end

-- TOSS: close-up overhead of pitch center
MODE_HANDLERS["Toss"] = function(_extra)
    lockCamera()
    local cfg = GameConfig.MATCH_CAMERAS.Toss
    tweenCamera(configToCFrame(cfg), cfg.Duration)
end

local _currentEnd: number = 1
local _isBatter: boolean = true

-- BATTING & MATCHPLAY: Position camera directly behind the local player's avatar
MODE_HANDLERS["Batting"] = function(extra)
    stopOrbit()
    local cfg = GameConfig.MATCH_CAMERAS.Batting
    local endNum = (extra and extra.CurrentEnd) or _currentEnd or 1
    if extra and extra.IsBatter ~= nil then
        _isBatter = extra.IsBatter
    end
    _currentEnd = endNum

    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?

    if hrp then
        -- Behind-the-player camera dynamically anchored to the local character's position and orientation
        local camOffset = CFrame.new(1.2, 4.5, 16.5)
        local lookOffset = CFrame.new(0, 1.5, -45)
        local camPos = (hrp.CFrame * camOffset).Position
        local lookPos = (hrp.CFrame * lookOffset).Position
        tweenCamera(CFrame.new(camPos, lookPos), cfg.Duration)
    else
        -- Fallback: Pitch-anchored calculations based on role and over end
        local worldPos, lookAt
        if _isBatter then
            if endNum == 1 then
                -- Batter at South (-288) facing North (-332)
                worldPos = Vector3.new(1.2, 7.5, -272)
                lookAt   = Vector3.new(0, 4.5, -332)
            else
                -- Batter at North (-332) facing South (-288)
                worldPos = Vector3.new(-1.2, 7.5, -348)
                lookAt   = Vector3.new(0, 4.5, -288)
            end
        else
            if endNum == 1 then
                -- Bowler at North (-332) facing South (-288)
                worldPos = Vector3.new(0, 7.5, -348)
                lookAt   = Vector3.new(0, 4.5, -288)
            else
                -- Bowler at South (-288) facing North (-332)
                worldPos = Vector3.new(0, 7.5, -272)
                lookAt   = Vector3.new(0, 4.5, -332)
            end
        end
        tweenCamera(CFrame.new(worldPos, lookAt), cfg.Duration)
    end
end

-- WICKET: dramatic dramatic tight push toward pitch
MODE_HANDLERS["Wicket"] = function(_extra)
    stopOrbit()
    local cfg    = GameConfig.MATCH_CAMERAS.Wicket
    local target = configToCFrame(cfg)
    local tween  = tweenCamera(target, cfg.Duration, Enum.EasingStyle.Sine)

    -- Camera shake: rapid micro-offsets to simulate shock
    local shakeConn: RBXScriptConnection
    local shakeEnd = os.clock() + 0.8
    shakeConn = RunService.Heartbeat:Connect(function()
        if os.clock() > shakeEnd then
            shakeConn:Disconnect()
            return
        end
        local shake = Vector3.new(
            (math.random() - 0.5) * 0.3,
            (math.random() - 0.5) * 0.3,
            0
        )
        Camera.CFrame = Camera.CFrame + shake
    end)
end

-- INNINGS BREAK: aerial shot over stadium
MODE_HANDLERS[Enums.MatchPhase.InningsBreak] = function(_extra)
    stopOrbit()
    local cfg = GameConfig.MATCH_CAMERAS.InningsBreak
    tweenCamera(configToCFrame(cfg), cfg.Duration)
end

-- VICTORY: slow orbit around winner character
MODE_HANDLERS["Victory"] = function(extra)
    stopOrbit()
    lockCamera()
    local cfg = GameConfig.MATCH_CAMERAS.Victory

    -- Try to find the winning player's character
    local winnerChar: Model? = nil
    if extra and extra.WinnerName then
        local player = Players:FindFirstChild(extra.WinnerName)
        if player then winnerChar = player.Character end
    end

    local center = winnerChar
        and (winnerChar.PrimaryPart and winnerChar.PrimaryPart.Position or _pitchAnchor.Position)
        or _pitchAnchor.Position

    _orbitActive = true
    local angle  = 0
    local radius = 15
    _orbitConn = RunService.Heartbeat:Connect(function(dt)
        if not _orbitActive then return end
        angle = angle + dt * 30  -- degrees per second
        local rad = math.rad(angle)
        local pos = center + Vector3.new(math.cos(rad) * radius, cfg.Offset.Y, math.sin(rad) * radius)
        Camera.CFrame = CFrame.new(pos, center + Vector3.new(0, 3, 0))
    end)
end

-- ─── Public API ───────────────────────────────────────────────────────────────

--- Set the world-space anchor for all camera calculations.
--- Call this once when the match server finishes building the pitch.
---@param cf CFrame
function MatchCameraController.setPitchAnchor(cf: CFrame)
    _pitchAnchor = cf
end

--- Switch to a named camera mode.
---@param mode      string   — mode name (Enums.MatchPhase or short string)
---@param extraData table?   — optional extra data (e.g. WinnerName)
function MatchCameraController.setMode(mode: string, extraData: table?)
    if _currentMode == mode and mode == "Batting" then
        -- Allow re-entering Batting to apply per-ball jitter
    elseif _currentMode == mode then
        return
    end

    _currentMode = mode
    local handler = MODE_HANDLERS[mode]
    if handler then
        handler(extraData)
    else
        -- Unknown mode: fall back to Batting angle
        MODE_HANDLERS["Batting"]()
    end
end

--- Return camera control to the player (end of match)
function MatchCameraController.release()
    stopOrbit()
    unlockCamera()
    _currentMode = ""
end

-- Listen for signal-driven camera changes (from MatchController)
SignalBus:Connect(Enums.Signal.MatchCameraMode, function(mode: string, extra: table?)
    MatchCameraController.setMode(mode, extra)
end)

return MatchCameraController
