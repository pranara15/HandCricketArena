--[[
    MatchController.client.lua
    ══════════════════════════════════════════════════════════════════
    Phase 3: Central client-side match orchestrator.

    WHY THIS MODULE EXISTS:
      This is the single entry point for all client-side match logic.
      It initialises every match sub-system (HUD, Camera, Sound, Crowd,
      Commentary, Animation), wires all incoming SignalBus events to the
      correct handlers, and translates server game state into visual /
      audio feedback.

    ENTRY POINT:
      LobbyController requires and calls MatchController.init() at startup.
      The controller stays dormant until the MatchIntroReceived signal
      arrives, then orchestrates the full match UI lifecycle.

    SIGNAL FLOW:
      NetworkManager bridges Server Remotes → SignalBus
      SignalBus → MatchController (this file)
          ↓  delegates to:
          ├─ MatchHUDController  (UI panels, scoreboard, number selection)
          ├─ MatchCameraController (cinematic cameras)
          ├─ CommentarySystem     (animated commentary ticker)
          ├─ CrowdSystem          (crowd reactions + particles)
          ├─ SoundSystem          (match audio)
          └─ AnimationController  (character animations)

    NETWORKING:
      Client → Server submissions go through NetworkManager.fireServer()
      which applies rate-limiting. The server validates all inputs
      and is the sole authority on game state.

    Location in Studio: StarterPlayer > StarterPlayerScripts > Controllers > MatchController
    Type: LocalScript (entry point — called from LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local GameConfig  = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LocalPlayer = Players.LocalPlayer

-- ─── Sub-System Requires ──────────────────────────────────────────────────────
-- script = StarterPlayerScripts/Controllers/MatchController.client.lua
-- script.Parent         = Controllers/
-- script.Parent.Parent  = StarterPlayerScripts/
local ControllersFolder = script.Parent
local StarterPlayerScripts = script.Parent.Parent
local UIFolder          = StarterPlayerScripts:WaitForChild("UI")
local SystemsFolder     = StarterPlayerScripts:WaitForChild("Systems")

local function req(folder, name)
    return require(folder:WaitForChild(name))
end

local _HUD:  any = nil
local _Cam:  any = nil
local _Comm: any = nil
local _Crowd:any = nil
local _Sound:any = nil
local _Anim: any = nil
local _Net:  any = nil

local function loadSubSystems()
    _HUD   = req(UIFolder,          "MatchHUDController")
    _Cam   = req(ControllersFolder, "MatchCameraController")
    _Sound = req(SystemsFolder,     "SoundSystem")
    _Crowd = req(SystemsFolder,     "CrowdSystem")
    _Comm  = req(SystemsFolder,     "CommentarySystem")
    _Anim  = req(SystemsFolder,     "AnimationController")
    _Net   = req(SystemsFolder,     "NetworkManager")

    -- Initialise all systems
    _HUD.init()
    _Sound.init()
    _Crowd.init()
    _Comm.init()
    _Anim.init()

    -- Make CommentarySystem accessible to HUD for label handoff
    _G.__CommentarySystem = _Comm
end

-- ─── State ────────────────────────────────────────────────────────────────────
local _matchId          = ""
local _localRole        = ""   -- "Batter" or "Bowler" for this session
local _inMatch          = false
local _tossWon          = false
local _tossWinnerName   = ""
local _innings          = 1
local _p1Name           = ""
local _tossPhaseHandled = false
local _lastPanelBall    = 0   -- track which ball the number panel was last opened for
local _gameplayStarted  = false  -- true once FirstInnings phase is received
local _inningsStarted   = false  -- resets per-innings so SecondInnings UI triggers correctly

-- ─── Helpers ──────────────────────────────────────────────────────────────────
local function fireServer(eventName: string, payload: table)
    if _Net then
        _Net.fireServer(eventName, payload)
    else
        -- Fallback: direct RemoteEvent fire
        local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
        local Events  = Remotes:WaitForChild("Events", 5)
        local re = Events:FindFirstChild(eventName) :: RemoteEvent?
        if re then re:FireServer(payload) end
    end
end

-- Mute / restore lobby background music across match lifecycle
local SoundService = game:GetService("SoundService")
local function setLobbyMusicVolume(vol: number)
    -- Server-streamed lobby BGM lives in SoundService
    local bgm = SoundService:FindFirstChild("LobbyBGM") :: Sound?
    if not bgm then
        bgm = SoundService:WaitForChild("LobbyBGM", 2) :: Sound?
    end
    if bgm then
        if vol == 0 then
            game:GetService("TweenService"):Create(
                bgm,
                TweenInfo.new(0.5, Enum.EasingStyle.Sine),
                { Volume = 0 }
            ):Play()
            task.delay(0.5, function()
                if _inMatch and bgm.Volume <= 0.01 then
                    bgm:Pause()
                end
            end)
        else
            if not bgm.SoundId or bgm.SoundId == "" then
                bgm.SoundId = (GameConfig.AUDIO.BgMusic and GameConfig.AUDIO.BgMusic.Id) or "rbxassetid://142376088"
            end
            bgm.Looped = true
            if not bgm.IsPlaying then
                bgm:Play()
            end
            bgm.Volume = 0
            game:GetService("TweenService"):Create(
                bgm,
                TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
                { Volume = vol }
            ):Play()
        end
    end
    -- Client wind ambient lives in Workspace
    local wind = workspace:FindFirstChild("WindAmbient") :: Sound?
    if wind then
        game:GetService("TweenService"):Create(
            wind,
            TweenInfo.new(1.0, Enum.EasingStyle.Sine),
            { Volume = vol == 0 and 0 or (GameConfig.AUDIO.WindAmbient.Volume or 0.06) }
        ):Play()
    end
end

-- Hide / restore all lobby ScreenGuis during a match (preserves TouchGui & core mobile controls)
local function setLobbyGuisVisible(visible: boolean)
    local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
    if not visible then
        for _, gui in ipairs(PlayerGui:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Name ~= "MatchHUD" and gui.Name ~= "TouchGui" and gui.Name ~= "Chat" and gui.Name ~= "BubbleChat" and gui.Name ~= "PlayerList" then
                gui.Enabled = false
            end
        end
    else
        -- Re-enable ONLY persistent lobby HUD elements and core touch controls; keep modal dialogs closed
        local persistentGuis = {
            ["LobbyHUD"] = true,
            ["NotificationFrame"] = true,
            ["SocialHUD"] = true,
            ["SocialHUDExtension"] = true,
            ["InteractionPrompt"] = true,
            ["TouchGui"] = true,
            ["Chat"] = true,
            ["BubbleChat"] = true,
            ["PlayerList"] = true,
            ["ClubScreen"] = true,
            ["EventScreen"] = true,
            ["HallOfFameScreen"] = true,
            ["SpectateScreen"] = true,
        }
        for _, gui in ipairs(PlayerGui:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Name ~= "MatchHUD" then
                if persistentGuis[gui.Name] then
                    gui.Enabled = true
                else
                    gui.Enabled = false
                end
            end
        end
    end
end

local function returnToSpawn()
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.WalkSpeed = 16
            hum.UseJumpPower = true
            hum.JumpPower = 50
            hum.JumpHeight = 7.2
            hum.PlatformStand = false
            hum.Sit = false
        end
        local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
        if hrp then
            hrp.CFrame = CFrame.new(0, 3, 60)
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        else
            char:PivotTo(CFrame.new(0, 3, 60))
        end
    end
end

-- Determine if local player is the batter from a state payload
local function amIBatter(state: table): boolean
    if state.BatterIsP1 == nil then return _localRole == Enums.BattingRole.Batter end
    local isP1 = (LocalPlayer.DisplayName == _p1Name or LocalPlayer.Name == _p1Name)
    return (state.BatterIsP1 and isP1) or (not state.BatterIsP1 and not isP1)
end

-- ─── Event Handlers ───────────────────────────────────────────────────────────

-- 1. Match Intro: VS screen
local function onMatchIntro(data: table)
    _matchId           = data.MatchId or ""
    _p1Name            = data.Player1Name or ""
    _inMatch           = true
    _tossPhaseHandled  = false  -- reset for new match
    _lastPanelBall     = 0      -- reset panel tracker for new match
    _inningsStarted    = false  -- reset innings tracker

    -- Fade out lobby music so it doesn't overlap match audio
    setLobbyMusicVolume(0)
    -- Hide all lobby GUIs so they don't show under/over the match UI
    setLobbyGuisVisible(false)
    _gameplayStarted = false  -- reset for new match

    print(("[MatchController] Match intro received: %s vs %s"):format(
        data.Player1Name or "?", data.Player2Name or "?"))

    -- Cinematic intro camera
    _Cam.setMode(Enums.MatchPhase.Intro)

    -- Show VS screen
    _HUD.setMatchId(_matchId)
    _HUD.showIntro(data)

    -- Match intro presented cleanly
end

-- 2. Match State Sync: update scoreboard + determine role
local function onMatchStateSync(state: table)
    if state.MatchId ~= _matchId then return end

    -- Update local role tracking
    if state.BatterIsP1 ~= nil then
        local isP1 = (LocalPlayer.DisplayName == _p1Name or LocalPlayer.Name == _p1Name)
        _localRole = ((state.BatterIsP1 and isP1) or (not state.BatterIsP1 and not isP1))
            and Enums.BattingRole.Batter
            or  Enums.BattingRole.Bowler
        _HUD.setLocalRole(_localRole)
    end

    -- Update scoreboard
    _HUD.updateScoreboard(state)

    -- Camera: switch to dynamic angle behind local player once game starts & trigger role stance
    if state.Phase == Enums.MatchPhase.FirstInnings or state.Phase == Enums.MatchPhase.SecondInnings then
        _Cam.setMode("Batting", { CurrentEnd = state.CurrentEnd, IsBatter = (_localRole == Enums.BattingRole.Batter) })
        local roleAnim = (_localRole == Enums.BattingRole.Batter)
            and Enums.AnimationType.BattingStance
            or  Enums.AnimationType.BowlingStance
        _Anim.playOnCharacter(LocalPlayer.Name, roleAnim)
    end
end

-- 3. Toss Result
local function onTossResult(data: table)
    if data.MatchId ~= _matchId then return end

    _tossWinnerName = data.WinnerName or ""
    _tossWon = (data.WinnerName == LocalPlayer.DisplayName or data.WinnerName == LocalPlayer.Name)

    -- Camera: zoom to toss
    _Cam.setMode("Toss")

    -- Sound: coin flip (only if this is the initial toss result, not a bot-choice notification)
    if data.CoinResult ~= "" then
        _Sound.play("CoinFlip")
        -- Show result on toss screen
        _HUD.showTossResult(data)
        -- Crowd reacts
        _Crowd.react(Enums.CrowdReaction.Applause)
    end

    -- If local player won: show Bat/Bowl choice after coin animation
    task.delay(GameConfig.CRICKET.TOSS_FLIP_DURATION + 0.5, function()
        if _tossWon then
            _HUD.showTossChoice(data, function(choice: string)
                fireServer(Enums.RemoteEvent.TossChoiceRequest, {
                    MatchId = _matchId,
                    Choice  = choice,
                })
                -- Commentary
                SignalBus:Fire(Enums.Signal.CommentaryFire, "Normal",
                    LocalPlayer.DisplayName .. " chooses to " ..
                    (choice == Enums.BattingRole.Batter and "BAT" or "BOWL") .. " first!")
            end)
        else
            -- Bot won toss — show what CPU chose (field BotChose injected by server)
            local botChose = data.BotChose
            if botChose then
                -- Show a brief "CPU chose to BAT/BOWL" overlay, then dismiss
                SignalBus:Fire(Enums.Signal.CommentaryFire, "Normal",
                    (data.WinnerName or "CPU") .. " won the toss and chose to " .. botChose .. "!")
                -- Toss screen dismissed automatically when FirstInnings MatchStateSync arrives
            else
                -- Regular 2P match: show waiting message while toss winner chooses
                task.delay(0.5, function()
                    _HUD.showToss(_matchId, _p1Name)  -- refresh toss screen without buttons
                end)
            end
        end
    end)
end

-- 4. Ball Result: resolve the ball
local function onBallResult(data: table)
    if data.MatchId ~= _matchId then return end

    -- Show simultaneous reveal in number panel with Left/Right battle cards
    _HUD.showNumberReveal(data.BatterNumber, data.BowlerNumber, data.IsOut, data.BatterName, data.BowlerName, data.Runs)

    -- Update ball dot tracker
    _HUD.updateBallDot(data.BallNum, data.IsOut, data.Runs)

    -- Animate score on scoreboard
    _HUD.animateScore(data.Runs, data.IsOut)

    -- Display exact selections in top commentary ticker
    local batterName = data.BatterName or "Batter"
    local bowlerName = data.BowlerName or "Bowler"
    local bNum = data.BatterNumber or 0
    local wNum = data.BowlerNumber or 0

    local ballDetailStr = data.IsOut
        and ("⚡ OUT! %s [%d] vs %s [%d]  —  WICKET!"):format(batterName, bNum, bowlerName, wNum)
        or ("🏏 %s [%d] vs %s [%d]  →  +%d RUNS"):format(batterName, bNum, bowlerName, wNum, data.Runs or 0)

    SignalBus:Fire(Enums.Signal.CommentaryFire, "Normal", ballDetailStr)

    -- Camera: wicket = dramatic, else batting
    if data.IsOut then
        _Cam.setMode("Wicket")
        _Crowd.react(Enums.CrowdReaction.WicketGroan)
        _Sound.play("Wicket")

        -- Return to match angle after wicket drama
        task.delay(2.5, function()
            _Cam.setMode("Batting", { IsBatter = (_localRole == Enums.BattingRole.Batter) })
        end)
    else
        if data.Runs == 6 then
            _Crowd.react(Enums.CrowdReaction.BigCheer)
            _Sound.play("BatHit")
            SignalBus:Fire(Enums.Signal.CommentaryFire, "Six")
        elseif data.Runs > 0 then
            _Crowd.react(Enums.CrowdReaction.SmallCheer)
            _Sound.play("BatHit")
        end
    end

    -- Ball-in-air + fireworks animations with equipped cosmetics
    if data.IsSix then
        SignalBus:Fire("BallAnimation", "Six", data.BallSkin)    -- arc ball to stands
    end
    if data.IsWicket then
        SignalBus:Fire("BallAnimation", "Wicket", data.BallSkin) -- ball hits stumps
    end
    if data.Fireworks then
        SignalBus:Fire("FireworksBurst", data.IsWicket and "Wicket" or "Six", data.CelebrationEffect)
    end

    -- Milestone celebrations
    if data.Milestone then
        SignalBus:Fire(Enums.Signal.SpecialMoment, data.Milestone, data.TotalScore)
        SignalBus:Fire(Enums.Signal.CrowdReact, Enums.CrowdReaction.BigCheer)
        SignalBus:Fire(Enums.Signal.CommentaryFire, "Milestone")
        _Sound.play("MilestoneRun")
    end

    -- Last ball special
    if data.IsLastBall then
        SignalBus:Fire(Enums.Signal.CommentaryFire, "Close")
        _Sound.play("Whistle")
    end
end

-- 5. Countdown Tick: update number panel timer
local function onCountdownTick(data: table)
    if data.MatchId ~= _matchId then return end
    _HUD.updateCountdown(data.Seconds)

    -- Countdown sound on last 3 seconds
    if data.Seconds <= 3 and data.Seconds > 0 then
        _Sound.play("CountdownBeep")
    elseif data.Seconds == 0 then
        _Sound.play("FinalBeep")
    end

    -- Show number panel on the FIRST tick of each new ball
    local ballNum = data.BallNum or 0
    if ballNum > _lastPanelBall then
        _lastPanelBall = ballNum
        _HUD.showNumberPanel(_matchId, function(selectedNum: number)
            -- Fire number to server
            fireServer(Enums.RemoteEvent.NumberSubmit, {
                MatchId = _matchId,
                Number  = selectedNum,
            })
            SignalBus:Fire(Enums.Signal.NumberSelected, selectedNum)
            _HUD.setNumberPanelWaiting()
        end)
    end
end

-- 6. Innings Break
local function onInningsBreak(data: table)
    if data.MatchId ~= _matchId then return end
    _innings = 2

    -- ── KEY FIX ──────────────────────────────────────────────────────────────
    -- Server resets TotalBalls to 0 for innings 2, so ball IDs restart from 1.
    -- Without this reset, "ballNum (1) > _lastPanelBall (18)" is always false
    -- and the number-selection panel never opens during innings 2 batting.
    _lastPanelBall = 0
    _inningsStarted = false  -- allow SecondInnings sync to re-arm panel
    -- ─────────────────────────────────────────────────────────────────────────

    _Cam.setMode(Enums.MatchPhase.InningsBreak)
    _Crowd.react(Enums.CrowdReaction.Applause)
    _Sound.play("Whistle")
    _HUD.showInningsBreak(data)

    SignalBus:Fire(Enums.Signal.CommentaryFire, "Chase",
        "Target: " .. (data.Target or "?") .. "  Can they chase it down?")
end

-- 7. Match Result: final winner screen
local function onMatchEnded(data: table)
    if data.MatchId ~= _matchId and data.MatchId ~= "" then return end

    _inMatch = false

    -- Immediately dismiss all in-game HUD widgets (ScoreBar, NumberPanel, BallDots)
    _HUD.dismissGameplayHUD()

    -- Restore lobby music volume
    setLobbyMusicVolume(GameConfig.AUDIO.BgMusic.Volume or 0.25)

    -- Check if local player was the quitter who forfeited
    local isLocalQuitter = data.Forfeit and (data.IsQuitter == true or data.QuitterName == LocalPlayer.DisplayName or data.QuitterName == LocalPlayer.Name)
    if isLocalQuitter then
        _HUD.teardown()
        local RewardUI = script.Parent.Parent:WaitForChild("UI"):FindFirstChild("MatchRewardUI")
        if RewardUI then require(RewardUI).close() end
        _Cam.release()
        _Sound.stopAll()
        returnToSpawn()
        setLobbyGuisVisible(true)
        _matchId = ""

        -- Display Post-Quit Prompt
        _HUD.showPostQuitPrompt(
            function()
                fireServer(Enums.RemoteEvent.JoinQueue, "Ranked")
                SignalBus:Fire(Enums.Signal.UIToggle, Enums.Panel.Queue, true, "Ranked")
            end,
            function()
                -- Not Now clicked: remains in lobby Idle
            end
        )
        return
    end

    -- Camera & Audio: victory / defeat mode
    if data.IsWinner then
        _Cam.setMode("Victory", { WinnerName = LocalPlayer.DisplayName })
        _Crowd.react(Enums.CrowdReaction.Victory)
        _Sound.play("Victory")
        if data.Forfeit then
            SignalBus:Fire(Enums.Signal.CommentaryFire, "Normal",
                (data.QuitterName or "Opponent") .. " forfeited! " .. LocalPlayer.DisplayName .. " wins!")
        else
            SignalBus:Fire(Enums.Signal.CommentaryFire, "Normal",
                LocalPlayer.DisplayName .. " wins! What a match!")
        end
    else
        _Crowd.react(Enums.CrowdReaction.Applause)
        _Sound.play("Defeat")
        SignalBus:Fire(Enums.Signal.CommentaryFire, "Normal",
            data.WinnerName .. " wins! Great game!")
    end

    -- Show Full Post-Match Results Screen with "Play Again" and "Return to Lobby" options
    _HUD.showResult(data,
        -- On Play Again / Re-queue Clicked:
        function()
            _HUD.teardown()
            _Cam.release()
            _Sound.stopAll()
            returnToSpawn()
            setLobbyGuisVisible(true)
            setLobbyMusicVolume(GameConfig.AUDIO.BgMusic.Volume or 0.25)
            _matchId = ""

            if data.IsPractice then
                -- Open Mode Select or start bot duel
                local modeSg = LocalPlayer.PlayerGui:FindFirstChild("ModeSelectPanel") :: ScreenGui?
                if modeSg then
                    modeSg.Enabled = true
                else
                    fireServer(Enums.RemoteEvent.InteractObject, "PracticeEntrance")
                end
            else
                fireServer(Enums.RemoteEvent.JoinQueue, "Ranked")
                SignalBus:Fire(Enums.Signal.UIToggle, Enums.Panel.Queue, true, "Ranked")
            end
        end,
        -- On Return to Lobby Clicked:
        function()
            _HUD.teardown()
            _Cam.release()
            _Sound.stopAll()
            returnToSpawn()
            setLobbyGuisVisible(true)
            setLobbyMusicVolume(GameConfig.AUDIO.BgMusic.Volume or 0.25)
            _matchId = ""
        end
    )
end

-- 8. Toss Phase Begin (detected via MatchStateSync with Phase=Toss)
local function onMatchPhaseToss(state: table)
    -- Dismiss intro screen
    _HUD.dismissIntroAndToss()  -- This also builds scoreboard + ball dots + ticker
    _Comm.setLabel(_HUD.getCommentaryLabel())  -- Re-set in case it changed

    -- Show toss screen
    _HUD.showToss(_matchId, state.Player1Name or _p1Name)

    -- Camera: toss angle
    _Cam.setMode("Toss")
end

-- Unified MatchStateSync handler (calls sub-handlers by phase)
local function onMatchStateSyncFull(state: table)
    if state.MatchId ~= _matchId then return end

    -- Toss phase: show toss UI
    if state.Phase == Enums.MatchPhase.Toss and not _tossPhaseHandled then
        _tossPhaseHandled = true
        onMatchPhaseToss(state)
    end

    -- Gameplay started: dismiss any lingering toss / choice screens
    local isGameplay = state.Phase == Enums.MatchPhase.FirstInnings
        or state.Phase == Enums.MatchPhase.SecondInnings
    if isGameplay and not _gameplayStarted then
        _gameplayStarted = true
        _HUD.dismissTossScreens()
        _Cam.setMode("Batting", { CurrentEnd = state.CurrentEnd, IsBatter = (_localRole == Enums.BattingRole.Batter) })
    end

    -- Second innings starts: re-arm the number panel so ball 1 triggers it
    if state.Phase == Enums.MatchPhase.SecondInnings and not _inningsStarted then
        _inningsStarted = true
        _lastPanelBall  = 0  -- guarantees CountdownTick BallNum=1 > 0 → panel opens
    end

    -- Always update scoreboard data
    onMatchStateSync(state)
end

-- ─── Toss Call Relay ──────────────────────────────────────────────────────────
-- HUD fires this internal signal when local player clicks Heads/Tails
-- Connected inside init() to avoid firing before _Net is ready

-- ─── Public API ───────────────────────────────────────────────────────────────
local MatchController = {}
local _initialized = false

function MatchController.init()
    if _initialized then return end
    _initialized = true

    -- Load all sub-systems
    loadSubSystems()

    -- Toss call relay (wired here so _Net is ready)
    SignalBus:Connect("MatchHUD_TossCall", function(payload: table)
        fireServer(Enums.RemoteEvent.TossRequest, payload)
    end)

    -- Wire SignalBus listeners
    SignalBus:Connect(Enums.Signal.MatchIntroReceived,  onMatchIntro)
    SignalBus:Connect(Enums.Signal.TossResultReceived,  onTossResult)
    SignalBus:Connect(Enums.Signal.MatchStateSynced,    onMatchStateSyncFull)
    SignalBus:Connect(Enums.Signal.BallResolved,        onBallResult)
    SignalBus:Connect(Enums.Signal.CountdownTick,       onCountdownTick)
    SignalBus:Connect(Enums.Signal.InningsChanged,      onInningsBreak)
    SignalBus:Connect(Enums.Signal.MatchEnded,          onMatchEnded)
    -- Post-match return / rematch signals
    SignalBus:Connect("ReturnLobbyRequested", function()
        _HUD.teardown()
        local RewardUI = script.Parent.Parent:WaitForChild("UI"):FindFirstChild("MatchRewardUI")
        if RewardUI then require(RewardUI).close() end
        _Cam.release()
        _Sound.stopAll()
        returnToSpawn()
        setLobbyGuisVisible(true)
        if _matchId ~= "" then
            fireServer(Enums.RemoteEvent.PlayAgainRequest, {
                MatchId   = _matchId,
                PlayAgain = false,
            })
            _matchId = ""
        end
    end)

    SignalBus:Connect("PlayAgainRequested", function()
        _HUD.teardown()
        local RewardUI = script.Parent.Parent:WaitForChild("UI"):FindFirstChild("MatchRewardUI")
        if RewardUI then require(RewardUI).close() end
        _Cam.release()
        _Sound.stopAll()
        if _matchId ~= "" then
            fireServer(Enums.RemoteEvent.PlayAgainRequest, {
                MatchId   = _matchId,
                PlayAgain = true,
            })
            _matchId = ""
        end
    end)

    print("[MatchController] Online. All match event listeners active.")
end

return MatchController
