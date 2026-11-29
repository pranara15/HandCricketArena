--[[
    AnimationController.client.lua
    ══════════════════════════════════════════════════════════════════
    Phase 3: Character animation playback controller.

    WHY THIS MODULE EXISTS:
      The server (AnimationStateManager) broadcasts animation intents
      but cannot play them — only the client owning a character's
      replication can drive its Animator. This module listens for
      SignalBus "AnimationRequest" events and plays the appropriate
      animation on the relevant character's Animator.

    HOW IT CONNECTS:
      AnimationStateManager (Server) → PlayerAnimUpdate RemoteEvent
          → NetworkManager → SignalBus "AnimationRequest"
              → AnimationController.playOnCharacter(playerName, animType)

    ALSO HANDLES (new in this update):
      SignalBus "BallAnimation"   → arc ball to stands (Six) or rush to stumps (Wicket)
      SignalBus "FireworksBurst"  → particle fireworks at pitch centre

    ANIMATION IDS:
      All IDs come from GameConfig.ANIMATION_IDS. When an ID is 0
      or missing, the controller falls back to a graceful no-op so
      the game doesn't error with placeholder data.

    Location in Studio: StarterPlayer > StarterPlayerScripts > Systems > AnimationController
    Type: ModuleScript (required by MatchController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local Workspace         = game:GetService("Workspace")
local Debris            = game:GetService("Debris")
local RunService        = game:GetService("RunService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LocalPlayer = Players.LocalPlayer

local AnimationController = {}

-- Cache of loaded Animation objects: _cache[animType] = Animation
local _animCache: { [string]: Animation } = {}
-- Cache of active AnimationTrack per character: _activeTracks[character][animType] = AnimationTrack
local _activeTracks: { [Model]: { [string]: AnimationTrack } } = {}
-- Stance locks per character: _activeStances[character] = "BowlingStance" | "BattingStance"
local _activeStances: { [Model]: string } = {}

-- ─── Pitch Constants ──────────────────────────────────────────────────────────
-- Must match the server-side pitch position used in CricketGameplayService
local PITCH_CENTER    = Vector3.new(0, 3,  -310)
local STANDS_TARGET_N = Vector3.new(0, 35, -380)  -- northern stands (behind bowler)
local STANDS_TARGET_S = Vector3.new(0, 35, -240)  -- southern stands (behind batter)
local STUMPS_POSITION = Vector3.new(0, 3,  -320)  -- bowler's stump end

-- ─── Helpers ──────────────────────────────────────────────────────────────────
local function getAnimId(animType: string): number
    return GameConfig.ANIMATION_IDS[animType] or 0
end

local function getOrCreateAnimation(animType: string): Animation?
    if _animCache[animType] then return _animCache[animType] end

    local id = getAnimId(animType)
    if id == 0 then return nil end  -- Placeholder: no animation assigned

    local anim     = Instance.new("Animation")
    anim.AnimationId = "rbxassetid://" .. tostring(id)
    _animCache[animType] = anim
    return anim
end

local function getAnimator(character: Model): Animator?
    local hum = character:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    return hum:FindFirstChildOfClass("Animator")
end

-- Stop the previously playing animation of the same logical type
local function stopPrevious(character: Model, animType: string)
    _activeTracks[character] = _activeTracks[character] or {}
    local prev = _activeTracks[character][animType]
    if prev and prev.IsPlaying then
        prev:Stop(0.15)  -- fast cross-fade
    end
end

local _initialMotorsC0: { [Motor6D]: CFrame } = {}

local function findMotor(char: Model, targetName: string): Motor6D?
    local targetClean = targetName:gsub("[%s_]+", ""):lower()
    for _, desc in ipairs(char:GetDescendants()) do
        if desc:IsA("Motor6D") then
            local cleanName = desc.Name:gsub("[%s_]+", ""):lower()
            if cleanName == targetClean then
                return desc
            end
        end
    end
    return nil
end

local function tweenMotor(motor: Motor6D?, targetC0: CFrame, duration: number)
    if not motor or not motor.Parent then return end
    if not _initialMotorsC0[motor] then
        _initialMotorsC0[motor] = motor.C0
    end
    task.spawn(function()
        local startC0 = motor.C0
        local startTime = os.clock()
        while motor and motor.Parent do
            local elapsed = os.clock() - startTime
            local alpha = math.clamp(elapsed / math.max(0.01, duration), 0, 1)
            local t = 1 - (1 - alpha) * (1 - alpha) -- Quad out easing
            pcall(function()
                motor.C0 = startC0:Lerp(targetC0, t)
            end)
            if alpha >= 1 then break end
            task.wait()
        end
    end)
end

-- ─── Procedural Motion Fallback Engine ─────────────────────────────────────────
local function playProceduralFallback(character: Model, animType: string)
    local rightShoulder = findMotor(character, "RightShoulder") or findMotor(character, "Right Shoulder")
    local leftShoulder  = findMotor(character, "LeftShoulder") or findMotor(character, "Left Shoulder")
    local rightElbow    = findMotor(character, "RightElbow")
    local rightWrist    = findMotor(character, "RightWrist")
    local waist         = findMotor(character, "Waist") or findMotor(character, "Root") or findMotor(character, "RootJoint")

    if animType == Enums.AnimationType.BattingStance then
        _activeStances[character] = Enums.AnimationType.BattingStance
        -- Ready batting stance: right shoulder raised holding bat handle, left shoulder guiding
        if rightShoulder and leftShoulder then
            local rOrig = _initialMotorsC0[rightShoulder] or rightShoulder.C0
            local lOrig = _initialMotorsC0[leftShoulder] or leftShoulder.C0
            _initialMotorsC0[rightShoulder] = rOrig
            _initialMotorsC0[leftShoulder] = lOrig

            local batStanceR = rOrig * CFrame.Angles(math.rad(45), math.rad(-30), math.rad(25))
            local batStanceL = lOrig * CFrame.Angles(math.rad(35), math.rad(25), math.rad(-15))
            tweenMotor(rightShoulder, batStanceR, 0.25)
            tweenMotor(leftShoulder, batStanceL, 0.25)
        end
    elseif animType == Enums.AnimationType.BowlingStance then
        _activeStances[character] = Enums.AnimationType.BowlingStance
        -- Ready bowling stance: right arm raised high in the air holding the ball ready to bowl
        if rightShoulder then
            local rOrig = _initialMotorsC0[rightShoulder] or rightShoulder.C0
            _initialMotorsC0[rightShoulder] = rOrig
            local bowlStanceR = rOrig * CFrame.Angles(math.rad(150), math.rad(-15), math.rad(10))
            tweenMotor(rightShoulder, bowlStanceR, 0.25)
        end
        if leftShoulder then
            local lOrig = _initialMotorsC0[leftShoulder] or leftShoulder.C0
            _initialMotorsC0[leftShoulder] = lOrig
            local bowlStanceL = lOrig * CFrame.Angles(math.rad(65), math.rad(20), math.rad(-15))
            tweenMotor(leftShoulder, bowlStanceL, 0.25)
        end
        if rightElbow then
            local eOrig = _initialMotorsC0[rightElbow] or rightElbow.C0
            _initialMotorsC0[rightElbow] = eOrig
            local bowlElbow = eOrig * CFrame.Angles(math.rad(20), 0, 0)
            tweenMotor(rightElbow, bowlElbow, 0.25)
        end
    elseif animType == Enums.AnimationType.BatHit then
        _activeStances[character] = nil
        -- Smooth, punchy bat swing motion
        if rightShoulder then
            local rOrig = _initialMotorsC0[rightShoulder] or rightShoulder.C0
            local swingC0 = rOrig * CFrame.Angles(math.rad(65), math.rad(-75), math.rad(45))
            tweenMotor(rightShoulder, swingC0, 0.12)
            task.delay(0.18, function()
                local batStanceR = rOrig * CFrame.Angles(math.rad(45), math.rad(-30), math.rad(25))
                tweenMotor(rightShoulder, batStanceR, 0.25)
                _activeStances[character] = Enums.AnimationType.BattingStance
            end)
        end
    elseif animType == Enums.AnimationType.Celebration or animType == Enums.AnimationType.Victory then
        _activeStances[character] = nil
        -- High-energy victory cheer / fist pump
        if rightShoulder and leftShoulder then
            local rOrig = _initialMotorsC0[rightShoulder] or rightShoulder.C0
            local lOrig = _initialMotorsC0[leftShoulder] or leftShoulder.C0
            local cheerR = rOrig * CFrame.Angles(math.rad(140), 0, math.rad(25))
            local cheerL = lOrig * CFrame.Angles(math.rad(140), 0, math.rad(-25))
            tweenMotor(rightShoulder, cheerR, 0.2)
            tweenMotor(leftShoulder, cheerL, 0.2)
            task.delay(1.2, function()
                tweenMotor(rightShoulder, rOrig, 0.3)
                tweenMotor(leftShoulder, lOrig, 0.3)
            end)
        end
    elseif animType == Enums.AnimationType.WicketReaction or animType == Enums.AnimationType.Defeat or animType == Enums.AnimationType.Disappointed then
        _activeStances[character] = nil
        -- Defeat slump / disbelief
        if waist then
            local wOrig = _initialMotorsC0[waist] or waist.C0
            _initialMotorsC0[waist] = wOrig
            local slumpC0 = wOrig * CFrame.Angles(math.rad(-25), 0, 0)
            tweenMotor(waist, slumpC0, 0.3)
            task.delay(1.2, function()
                tweenMotor(waist, wOrig, 0.4)
            end)
        end
    else
        _activeStances[character] = nil
    end
end

-- ─── Core Playback ────────────────────────────────────────────────────────────
local function playAnimation(character: Model, animType: string)
    local animator = getAnimator(character)
    if not animator then return end

    local anim = getOrCreateAnimation(animType)
    if not anim then
        -- Use built-in procedural animation
        playProceduralFallback(character, animType)
        return
    end

    stopPrevious(character, animType)

    local ok, track = pcall(function()
        return animator:LoadAnimation(anim)
    end)

    if not ok or not track then
        playProceduralFallback(character, animType)
        return
    end

    -- For stance animations loop them; for actions play once
    local loopingTypes = {
        [Enums.AnimationType.Idle]          = true,
        [Enums.AnimationType.BattingStance] = true,
        [Enums.AnimationType.BowlingStance] = true,
    }

    if not loopingTypes[animType] then
        track.Looped = false
    else
        track.Looped = true
    end

    pcall(function()
        track:Play()
    end)
    _activeTracks[character] = _activeTracks[character] or {}
    _activeTracks[character][animType] = track
end

-- Helper to create ball with custom cosmetic skin
local function createMatchBall(ballSkinId: string?): (Part, PointLight)
    local ball          = Instance.new("Part")
    ball.Name           = "CricketBall"
    ball.Shape          = Enum.PartType.Ball
    ball.Size           = Vector3.new(1.2, 1.2, 1.2)
    ball.Anchored       = true
    ball.CanCollide     = false
    ball.CastShadow     = false

    local skin = ballSkinId or "ball_white"
    local isFlame = skin:find("flame") or skin:find("fire")
    local isNebula = skin:find("nebula") or skin:find("cosmic")
    local isGold = skin:find("golden") or skin:find("gold")
    local isWhite = skin:find("white")

    local ballColor = isFlame and Color3.fromRGB(255, 75, 20)
        or (isNebula and Color3.fromRGB(120, 40, 240)
        or (isGold and Color3.fromRGB(255, 215, 0)
        or (isWhite and Color3.fromRGB(245, 245, 245) or Color3.fromRGB(220, 30, 30))))

    local ballMat = (isFlame or isNebula) and Enum.Material.Neon
        or (isGold and Enum.Material.Glass
        or Enum.Material.SmoothPlastic)

    ball.Material = ballMat
    ball.Color = ballColor

    local glow          = Instance.new("PointLight")
    glow.Brightness     = 2.8
    glow.Range          = 16
    glow.Color          = isFlame and Color3.fromRGB(255, 120, 30)
        or (isNebula and Color3.fromRGB(180, 80, 255)
        or (isGold and Color3.fromRGB(255, 220, 80)
        or Color3.fromRGB(255, 100, 100)))
    glow.Parent         = ball

    -- Trail particle for flame or nebula balls
    if isFlame or isNebula then
        local pe = Instance.new("ParticleEmitter")
        pe.Name = "BallVFX"
        pe.Texture = "rbxassetid://6404953481"
        pe.Color = isFlame and ColorSequence.new(Color3.fromRGB(255, 200, 50), Color3.fromRGB(255, 50, 0))
            or ColorSequence.new(Color3.fromRGB(200, 100, 255), Color3.fromRGB(60, 200, 255))
        pe.Size = NumberSequence.new(0.45, 0.0)
        pe.Lifetime = NumberRange.new(0.3, 0.6)
        pe.Speed = NumberRange.new(0.5, 2.0)
        pe.LightEmission = 0.95
        pe.Rate = 28
        pe.Parent = ball
    end

    return ball, glow
end

-- ─── Ball Arc Animation (Six) ─────────────────────────────────────────────────
-- Spawns a glowing ball Part and tweens it in a parabolic arc to the stands.
local function playBallSixAnimation(ballSkinId: string?)
    local ball, glow    = createMatchBall(ballSkinId)
    ball.Name           = "CricketBall_Six"
    ball.Position       = PITCH_CENTER
    ball.Parent         = Workspace
    Debris:AddItem(ball, 4)  -- auto-destroy after 4s regardless

    -- Choose a random stand target (north or south, with X scatter)
    local xScatter      = (math.random() - 0.5) * 40
    local target        = (math.random() > 0.5) and STANDS_TARGET_N or STANDS_TARGET_S
    target              = Vector3.new(target.X + xScatter, target.Y, target.Z)

    -- Three-phase tween: rise → peak → fall into stands
    local peak          = Vector3.new(
        (PITCH_CENTER.X + target.X) / 2,
        PITCH_CENTER.Y + 55,
        (PITCH_CENTER.Z + target.Z) / 2
    )
    local info1 = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local info2 = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

    TweenService:Create(ball, info1, { Position = peak }):Play()

    task.delay(0.7, function()
        if not ball or not ball.Parent then return end
        TweenService:Create(ball, info2, { Position = target }):Play()
        -- Fade out on impact
        task.delay(0.6, function()
            if ball and ball.Parent then
                TweenService:Create(ball, TweenInfo.new(0.3), { Transparency = 1 }):Play()
            end
        end)
    end)
end

-- ─── Ball + Stumps Wicket Animation ───────────────────────────────────────────
-- Ball shoots low and fast into the stumps, then stump Parts scatter outward.
local function playWicketAnimation(ballSkinId: string?)
    local ball, ballGlow = createMatchBall(ballSkinId)
    ball.Name           = "CricketBall_Wicket"
    ball.Position       = PITCH_CENTER + Vector3.new(0, 0, 10)  -- start near batter end
    ball.Parent         = Workspace
    Debris:AddItem(ball, 3)

    -- Fast straight shot to stumps
    local ballTween     = TweenService:Create(ball,
        TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
        { Position = STUMPS_POSITION }
    )
    ballTween:Play()

    -- ── Stumps scattering after ball hits ────────────────────────────────────
    task.delay(0.45, function()
        if ball and ball.Parent then
            TweenService:Create(ball, TweenInfo.new(0.1), { Transparency = 1 }):Play()
        end

        -- Create 3 stump pieces that fly outward
        local STUMP_OFFSETS = { -1.2, 0, 1.2 }
        for j, xOff in ipairs(STUMP_OFFSETS) do
            local stump          = Instance.new("Part")
            stump.Name           = "Stump" .. j
            stump.Size           = Vector3.new(0.3, 3, 0.3)
            stump.Position       = STUMPS_POSITION + Vector3.new(xOff, 1.5, 0)
            stump.Anchored       = false   -- let physics take over
            stump.CanCollide     = false
            stump.Material       = Enum.Material.Wood
            stump.BrickColor     = BrickColor.new("White")
            stump.Parent         = Workspace
            Debris:AddItem(stump, 3)

            -- Apply an impulse to make stumps fly
            local bodyVel        = Instance.new("BodyVelocity")
            bodyVel.Velocity     = Vector3.new(
                xOff * 6 + (math.random() - 0.5) * 8,
                20 + math.random() * 8,
                (math.random() - 0.5) * 4
            )
            bodyVel.MaxForce     = Vector3.new(1e5, 1e5, 1e5)
            bodyVel.Parent       = stump

            -- Spin
            local bodyAV         = Instance.new("BodyAngularVelocity")
            bodyAV.AngularVelocity = Vector3.new(
                (math.random() - 0.5) * 15,
                (math.random() - 0.5) * 8,
                (math.random() - 0.5) * 15
            )
            bodyAV.MaxTorque     = Vector3.new(1e4, 1e4, 1e4)
            bodyAV.Parent        = stump

            -- Remove velocity after 0.3s so they fall naturally
            task.delay(0.3, function()
                if bodyVel and bodyVel.Parent then bodyVel:Destroy() end
                if bodyAV  and bodyAV.Parent  then bodyAV:Destroy() end
            end)
        end
    end)
end

-- ─── Thunder Strike Celebration ───────────────────────────────────────────────
local function playThunderStrike()
    local targetPos = PITCH_CENTER + Vector3.new(0, 0.5, 0)

    -- Sky lightning flash beam
    local bolt = Instance.new("Part")
    bolt.Name = "ThunderBolt"
    bolt.Size = Vector3.new(1.0, 140, 1.0)
    bolt.Position = targetPos + Vector3.new(0, 70, 0)
    bolt.Anchored = true
    bolt.CanCollide = false
    bolt.Material = Enum.Material.Neon
    bolt.Color = Color3.fromRGB(140, 230, 255)
    bolt.Parent = Workspace
    Debris:AddItem(bolt, 0.35)

    local flash = Instance.new("PointLight")
    flash.Color = Color3.fromRGB(180, 240, 255)
    flash.Range = 60
    flash.Brightness = 10
    flash.Parent = bolt

    -- Shockwave blast ring on pitch
    local ring = Instance.new("Part")
    ring.Name = "ThunderShockwave"
    ring.Shape = Enum.PartType.Cylinder
    ring.Size = Vector3.new(0.2, 2, 2)
    ring.CFrame = CFrame.new(targetPos) * CFrame.Angles(0, 0, math.rad(90))
    ring.Anchored = true
    ring.CanCollide = false
    ring.Material = Enum.Material.Neon
    ring.Color = Color3.fromRGB(100, 220, 255)
    ring.Parent = Workspace
    Debris:AddItem(ring, 0.8)

    TweenService:Create(ring, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Vector3.new(0.2, 32, 32),
        Transparency = 1,
    }):Play()
end

-- ─── Fireworks Burst ──────────────────────────────────────────────────────────
-- Spawns a ParticleEmitter-based fireworks burst or thunder strike.
-- eventType: "Six" (gold/orange) or "Wicket" (red/white)
local function playFireworks(eventType: string, celebrationEffectId: string?)
    if celebrationEffectId == "effect_thunder_strike" then
        playThunderStrike()
        return
    end

    local isSix = (eventType ~= "Wicket")

    -- Color palettes
    local colors = isSix and {
        Color3.fromRGB(255, 220,   0),   -- gold
        Color3.fromRGB(255, 140,  40),   -- orange
        Color3.fromRGB(255, 255, 180),   -- pale yellow
    } or {
        Color3.fromRGB(255,  60,  60),   -- red
        Color3.fromRGB(255, 255, 255),   -- white
        Color3.fromRGB(255, 180,  30),   -- amber
    }

    -- Spawn 5 burst emitters offset around the pitch center
    local BURST_POSITIONS = {
        PITCH_CENTER,
        PITCH_CENTER + Vector3.new(-8,  0,  0),
        PITCH_CENTER + Vector3.new( 8,  0,  0),
        PITCH_CENTER + Vector3.new( 0,  0, -6),
        PITCH_CENTER + Vector3.new( 0,  0,  6),
    }

    for _, bpos in ipairs(BURST_POSITIONS) do
        local anchor         = Instance.new("Part")
        anchor.Name          = "FireworkAnchor"
        anchor.Size          = Vector3.new(0.1, 0.1, 0.1)
        anchor.Position      = bpos + Vector3.new(0, 2, 0)
        anchor.Anchored      = true
        anchor.CanCollide    = false
        anchor.Transparency  = 1
        anchor.Parent        = Workspace
        Debris:AddItem(anchor, 4)

        -- Pick a color for this emitter
        local col = colors[math.random(1, #colors)]

        local emitter                = Instance.new("ParticleEmitter")
        emitter.Color                = ColorSequence.new({
            ColorSequenceKeypoint.new(0,   col),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(1,   col),
        })
        emitter.LightEmission        = 1
        emitter.LightInfluence       = 0
        emitter.Size                 = NumberSequence.new({
            NumberSequenceKeypoint.new(0,   0.4),
            NumberSequenceKeypoint.new(0.5, 0.8),
            NumberSequenceKeypoint.new(1,   0),
        })
        emitter.Transparency         = NumberSequence.new({
            NumberSequenceKeypoint.new(0,   0),
            NumberSequenceKeypoint.new(0.8, 0),
            NumberSequenceKeypoint.new(1,   1),
        })
        emitter.Speed                = NumberRange.new(20, 45)
        emitter.SpreadAngle          = Vector2.new(180, 180)
        emitter.Rate                 = 0           -- burst mode
        emitter.Lifetime             = NumberRange.new(0.8, 1.6)
        emitter.RotSpeed             = NumberRange.new(-90, 90)
        emitter.Rotation             = NumberRange.new(0, 360)
        emitter.Acceleration         = Vector3.new(0, -15, 0)
        emitter.Parent               = anchor

        -- Delayed burst (stagger between emitters for cascading effect)
        local delay = math.random() * 0.4
        task.delay(delay, function()
            if emitter and emitter.Parent then
                emitter:Emit(80)
            end
        end)
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function AnimationController.init()
    SignalBus:Connect(Enums.Signal.AnimationRequest, function(data: table)
        if typeof(data) ~= "table" then return end
        AnimationController.playOnCharacter(data.TargetPlayer, data.AnimType)
    end)

    -- Ball-in-air animation: "Six" or "Wicket" with custom ball skins
    SignalBus:Connect("BallAnimation", function(animType: string, ballSkinId: string?)
        if animType == "Six" then
            playBallSixAnimation(ballSkinId)
        elseif animType == "Wicket" then
            playWicketAnimation(ballSkinId)
        end
    end)

    -- Fireworks burst: "Six" or "Wicket" with celebration effects
    SignalBus:Connect("FireworksBurst", function(eventType: string, celebrationEffectId: string?)
        playFireworks(eventType, celebrationEffectId)
    end)

    -- Continuous Joint Pose Lock (overrides default idle animation Transform every frame)
    RunService.Stepped:Connect(function()
        for character, stance in pairs(_activeStances) do
            if character and character.Parent then
                local hum = character:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local rightShoulder = findMotor(character, "RightShoulder") or findMotor(character, "Right Shoulder")
                    local leftShoulder  = findMotor(character, "LeftShoulder") or findMotor(character, "Left Shoulder")
                    local rightElbow    = findMotor(character, "RightElbow")

                    if stance == Enums.AnimationType.BowlingStance then
                        -- High raised right arm holding the cricket ball up in the air
                        if rightShoulder then
                            rightShoulder.Transform = CFrame.Angles(math.rad(155), math.rad(-15), math.rad(10))
                        end
                        if rightElbow then
                            rightElbow.Transform = CFrame.Angles(math.rad(25), 0, 0)
                        end
                        if leftShoulder then
                            leftShoulder.Transform = CFrame.Angles(math.rad(65), math.rad(20), math.rad(-15))
                        end
                    elseif stance == Enums.AnimationType.BattingStance then
                        if rightShoulder then
                            rightShoulder.Transform = CFrame.Angles(math.rad(45), math.rad(-30), math.rad(25))
                        end
                        if leftShoulder then
                            leftShoulder.Transform = CFrame.Angles(math.rad(35), math.rad(25), math.rad(-15))
                        end
                    end
                end
            else
                _activeStances[character] = nil
            end
        end
    end)

    print("[AnimationController] Initialised. Listening for animation requests, ball animations, and fireworks.")
end

--- Play an animation on a named player's character.
---@param playerName string
---@param animType   string  — Enums.AnimationType value
function AnimationController.playOnCharacter(playerName: string, animType: string)
    -- Find player
    local player = Players:FindFirstChild(playerName)
    if not player then return end

    local character = player.Character
    if not character then return end

    -- Don't animate dead characters
    local hum = character:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end

    task.spawn(function()
        playAnimation(character, animType)
    end)
end

--- Stop all tracked animations on a character (e.g. match end cleanup)
---@param playerName string
function AnimationController.stopAll(playerName: string)
    local player = Players:FindFirstChild(playerName)
    if not player then return end
    local character = player.Character
    if not character then return end

    _activeStances[character] = nil

    local tracks = _activeTracks[character]
    if tracks then
        for _, track in pairs(tracks) do
            if track.IsPlaying then track:Stop() end
        end
        _activeTracks[character] = nil
    end

    -- Smoothly restore all procedural motor poses to default
    for motor, initC0 in pairs(_initialMotorsC0) do
        if motor and motor.Parent and motor:IsDescendantOf(character) then
            tweenMotor(motor, initC0, 0.3)
        end
    end
end

return AnimationController
