--[[
    CricketGameplayService.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 3: Core Hand Cricket Ball-by-Ball Gameplay Engine.

    WHY THIS MODULE EXISTS:
      Implements the full match flow from the MatchManager.initializeMatch()
      hook point. Handles toss, role assignment, per-ball number collection
      with server-side timer enforcement, ball resolution (runs/OUT),
      innings transitions, special moment detection, live feed updates,
      and final match result dispatch.

    HOW IT PLUGS IN:
      MatchManager.initializeMatch(matchRecord)
          └─► CricketGameplayService.startMatch(matchRecord)

    SERVER AUTHORITY:
      • All number submissions validated (player must be InMatch, number in range)
      • Both players must submit before resolution (no client can trigger reveal)
      • Timer auto-submits a random number if a player is too slow
      • Score state lives only on the server; clients receive read-only syncs

    REMOTE EVENTS USED:
      Incoming  (Client → Server):
        TossRequest         — player calls Heads or Tails
        TossChoiceRequest   — toss winner picks Bat or Bowl
        NumberSubmit        — player submits 1-6 each ball

      Outgoing  (Server → Client):
        MatchIntroStart     — triggers VS player intro screen
        TossResult          — coin outcome + winner identity
        MatchStateSync      — authoritative full state (score, overs, roles)
        BallResult          — per-ball outcome (runs / OUT + animation cues)
        CountdownTick       — per-second ball countdown
        InningsBreak        — innings change screen
        MatchResult         — final winner + stats payload
        PlayerAnimUpdate    — animation instruction broadcast

    Location in Studio: ServerScriptService > Managers > CricketGameplayService
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

-- ─── Remote Helpers ───────────────────────────────────────────────────────────
local Remotes  = ReplicatedStorage:WaitForChild("Remotes", 20)
local Events   = Remotes:WaitForChild("Events", 10)

local function RE(name: string): RemoteEvent?
    if not name or name == "" then
        warn("[CricketGameplayService] Remote name is nil or empty")
        return nil
    end
    return Events:WaitForChild(name, 10) :: RemoteEvent
end

-- Outgoing events
local matchIntroRE  = RE(Enums.RemoteEvent.MatchIntroStart)
local tossResultRE  = RE(Enums.RemoteEvent.TossResult)
local matchSyncRE   = RE(Enums.RemoteEvent.MatchStateSync)
local ballResultRE  = RE(Enums.RemoteEvent.BallResult)
local countdownRE   = RE(Enums.RemoteEvent.CountdownTick)
local inningsBreakRE= RE(Enums.RemoteEvent.InningsBreak)
local matchResultRE = RE(Enums.RemoteEvent.MatchResult)
local animUpdateRE  = RE(Enums.RemoteEvent.PlayerAnimUpdate)

-- Incoming events (connected below)
local tossRequestRE      = RE(Enums.RemoteEvent.TossRequest)
local tossChoiceRE       = RE(Enums.RemoteEvent.TossChoiceRequest)
local numberSubmitRE     = RE(Enums.RemoteEvent.NumberSubmit)
local forfeitMatchRE     = RE(Enums.RemoteEvent.ForfeitMatchRequest)

local _lastForfeitAction: { [Player]: number } = {}

-- ─── Config Aliases ───────────────────────────────────────────────────────────
local CRICKET  = GameConfig.CRICKET
local TOTAL_BALLS = CRICKET.OVERS_PER_INNINGS * CRICKET.BALLS_PER_OVER

-- ─── Active Game States ───────────────────────────────────────────────────────
-- _activeGames[matchId] = GameState table
local _activeGames: { [string]: table } = {}

-- ─── Helpers ──────────────────────────────────────────────────────────────────

-- Lobby Spawn & Stadium pitch CFrame anchors (Stadium Pitch is at Z = -310)
local LOBBY_SPAWN_CF   = CFrame.new(0, 3, 55)
local STADIUM_PITCH_CF = CFrame.new(0, 3, -310)

-- End 1 (Odd overs: Over 1, 3, 5) - Batter at South (-288 facing North towards bowler & camera), Bowler at North (-332 facing South)
local BATTER_CF_END1   = CFrame.new(0, 3, -288) * CFrame.Angles(0, 0, 0)
local BOWLER_CF_END1   = CFrame.new(0, 3, -332) * CFrame.Angles(0, math.rad(180), 0)

-- End 2 (Even overs: Over 2, 4, 6) - Batter at North (-332 facing South towards bowler & camera), Bowler at South (-288 facing North)
local BATTER_CF_END2   = CFrame.new(0, 3, -332) * CFrame.Angles(0, math.rad(180), 0)
local BOWLER_CF_END2   = CFrame.new(0, 3, -288) * CFrame.Angles(0, 0, 0)

local LOBBY_SPAWN_CF   = CFrame.new(0, 3, 60)

-- ─── Bat & Ball Equipment System ──────────────────────────────────────────
local function unequipBat(player: any)
    if not player then return end
    local char = (typeof(player) == "Instance" and player:IsA("Player")) and player.Character or player
    if char and typeof(char) == "Instance" then
        local existingBat = char:FindFirstChild("CricketBat")
        if existingBat then
            existingBat:Destroy()
        end
    end
end

local function unequipBall(player: any)
    if not player then return end
    local char = (typeof(player) == "Instance" and player:IsA("Player")) and player.Character or player
    if char and typeof(char) == "Instance" then
        local existingBall = char:FindFirstChild("CricketBall")
        if existingBall then
            existingBall:Destroy()
        end
    end
end

local function equipBat(player: any)
    if not player then return end
    local char = (typeof(player) == "Instance" and player:IsA("Player")) and player.Character or player
    if not char or typeof(char) ~= "Instance" then return end

    unequipBat(player)
    unequipBall(player)

    local rightHand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
    if not rightHand or not rightHand:IsA("BasePart") then return end

    local batId = "bat_golden"
    if typeof(player) == "Instance" and player:IsA("Player") then
        local pm = _G.ProfileManager
        if pm then
            local profile = pm.getProfile(player)
            if profile and profile.EquippedCosmetics and profile.EquippedCosmetics["CricketBat"] then
                batId = profile.EquippedCosmetics["CricketBat"]
            end
        end
    end

    local cam = _G.CosmeticApplierManager
    local batModel = cam and cam.createMatchBat(batId) or Instance.new("Model")
    if not cam then
        batModel.Name = "CricketBat"
        local handle = Instance.new("Part")
        handle.Name = "Handle"
        handle.Size = Vector3.new(0.28, 1.2, 0.28)
        handle.CanCollide = false
        handle.Massless = true
        handle.Parent = batModel
        batModel.PrimaryPart = handle
    end
    batModel.Name = "CricketBat"

    for _, p in ipairs(batModel:GetDescendants()) do
        if p:IsA("BasePart") then
            p.Anchored = false
            p.CanCollide = false
            p.Massless = true
        end
    end

    batModel.Parent = char

    local handle = batModel.PrimaryPart or batModel:FindFirstChild("Handle") :: BasePart?
    if handle then
        local isR6 = char:FindFirstChild("Torso") ~= nil
        local offset = isR6 and CFrame.new(0, -1.0, 0.3) or CFrame.new(0, -0.6, 0.25)
        handle.CFrame = rightHand.CFrame * offset * CFrame.Angles(math.rad(-35), math.rad(10), 0)
        local weldHand = Instance.new("WeldConstraint")
        weldHand.Part0 = rightHand
        weldHand.Part1 = handle
        weldHand.Parent = handle
    end
end

local function equipBall(player: any)
    if not player then return end
    local char = (typeof(player) == "Instance" and player:IsA("Player")) and player.Character or player
    if not char or typeof(char) ~= "Instance" then return end

    unequipBall(player)
    unequipBat(player)

    local rightHand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
    if not rightHand or not rightHand:IsA("BasePart") then return end

    local ballSkin = "ball_white"
    if typeof(player) == "Instance" and player:IsA("Player") then
        local pm = _G.ProfileManager
        if pm then
            local profile = pm.getProfile(player)
            if profile and profile.EquippedCosmetics and profile.EquippedCosmetics["BallSkin"] then
                ballSkin = profile.EquippedCosmetics["BallSkin"]
            end
        end
    end

    local cam = _G.CosmeticApplierManager
    local ballModel = cam and cam.createMatchBall(ballSkin) or Instance.new("Model")
    if not cam then
        ballModel.Name = "CricketBall"
        local ball = Instance.new("Part")
        ball.Name = "BallCore"
        ball.Shape = Enum.PartType.Ball
        ball.Size = Vector3.new(0.85, 0.85, 0.85)
        ball.Color = Color3.fromRGB(245, 245, 245)
        ball.CanCollide = false
        ball.Massless = true
        ball.Parent = ballModel
        ballModel.PrimaryPart = ball
    end
    ballModel.Name = "CricketBall"

    for _, p in ipairs(ballModel:GetDescendants()) do
        if p:IsA("BasePart") then
            p.Anchored = false
            p.CanCollide = false
            p.Massless = true
        end
    end

    ballModel.Parent = char

    local core = ballModel.PrimaryPart or ballModel:FindFirstChild("BallCore") :: BasePart?
    if core then
        local isR6 = char:FindFirstChild("Torso") ~= nil
        local offset = isR6 and CFrame.new(0, -0.9, 0.1) or CFrame.new(0, -0.35, 0.1)
        core.CFrame = rightHand.CFrame * offset
        local weldHand = Instance.new("WeldConstraint")
        weldHand.Part0 = rightHand
        weldHand.Part1 = core
        weldHand.Parent = core
    end
end

local function teleportCharacter(player: any, cf: CFrame?)
    if not cf then return end
    if typeof(player) == "Instance" and player:IsA("Player") and player.Parent then
        local char = player.Character
        if char then
            local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
            if hrp then
                hrp.CFrame = cf
            else
                char:PivotTo(cf)
            end
        end
    end
end

-- Fire to both players in a match (skips non-Player entries like bot proxies)
local function fireAll(matchId: string, re: RemoteEvent, payload: any)
    local gs = _activeGames[matchId]
    if not gs then return end
    for _, player in ipairs(gs.Players) do
        if typeof(player) == "Instance" and player:IsA("Player") and player.Parent then
            re:FireClient(player, payload)
        end
    end
end

-- Build the "OverString" e.g. "2.4" = over 2, ball 4
local function overString(ball: number): string
    local over  = math.floor((ball - 1) / CRICKET.BALLS_PER_OVER)
    local bInOv = ((ball - 1) % CRICKET.BALLS_PER_OVER) + 1
    return tostring(over) .. "." .. tostring(bInOv)
end

-- Check if a run count crossed a milestone
local function checkMilestone(oldRuns: number, newRuns: number): string?
    for _, m in ipairs(CRICKET.RUN_MILESTONES) do
        if oldRuns < m and newRuns >= m then
            return "Milestone" .. tostring(m)
        end
    end
    return nil
end

-- Broadcast animation to both clients (skips bot proxies)
local function broadcastAnim(matchId: string, player: Player, animType: string)
    local gs = _activeGames[matchId]
    if not gs then return end
    for _, p in ipairs(gs.Players) do
        if typeof(p) == "Instance" and p:IsA("Player") and p.Parent then
            animUpdateRE:FireClient(p, {
                TargetPlayer = player.Name,
                AnimType     = animType,
            })
        end
    end
end

-- Build full state sync payload from current GameState
local function buildStatePayload(gs: table): table
    local batter = gs.Batter
    local bowler = gs.Bowler
    local innings = gs.Innings  -- 1 or 2
    local totalBalls = gs.TotalBalls

    local oversStr = overString(totalBalls)
    local target   = innings == 2 and (gs.FirstInningsScore + 1) or nil
    local required = target and math.max(0, target - gs.CurrentScore) or nil
    local requiredBalls = innings == 2
        and math.max(0, TOTAL_BALLS - totalBalls + 1)
        or nil

    -- Current run rate
    local ballsBowled = math.max(1, totalBalls - 1)
    local crr = gs.CurrentScore / (ballsBowled / 6)

    local currentOver = math.floor(math.max(0, totalBalls - 1) / CRICKET.BALLS_PER_OVER) + 1
    local currentEnd  = (currentOver % 2 ~= 0) and 1 or 2

    return {
        MatchId       = gs.MatchId,
        Phase         = gs.Phase,
        Innings       = innings,
        CurrentEnd    = currentEnd,
        -- Batter stats
        BatterName    = batter and batter.DisplayName or "Batter",
        BatterScore   = gs.CurrentScore,
        BatterWickets = gs.Wickets,
        -- Bowler stats
        BowlerName    = bowler and bowler.DisplayName or "Bowler",
        -- Match progress
        TotalBalls    = totalBalls,
        Overs         = oversStr,
        TotalOvers    = CRICKET.OVERS_PER_INNINGS .. ".0",
        -- Chase info
        Target        = target,
        Required      = required,
        RequiredBalls = requiredBalls,
        -- Run rate
        CurrentRunRate  = math.floor(crr * 10) / 10,
        -- First innings score (for second innings display)
        FirstInningsScore = gs.FirstInningsScore,
        -- Player roles (for local player to know if they bat or bowl)
        Player1Name   = gs.Players[1] and gs.Players[1].DisplayName or "P1",
        Player2Name   = gs.Players[2] and gs.Players[2].DisplayName or "P2",
        BatterIsP1    = gs.Batter == gs.Players[1],
    }
end

-- Push live match feed update (updates stadium LED boards via LiveMatchFeedManager)
local function pushFeedUpdate(gs: table)
    local feed = _G.LiveMatchFeedManager
    if not feed then return end
    local innings = gs.Innings
    feed.updateFeed(gs.MatchId, {
        Player1Name = gs.Players[1] and gs.Players[1].DisplayName or "P1",
        Player2Name = gs.Players[2] and gs.Players[2].DisplayName or "P2",
        Score1      = (gs.Batter == gs.Players[1]) and gs.CurrentScore
                      or (innings == 2 and gs.FirstInningsScore or 0),
        Score2      = (gs.Batter == gs.Players[2]) and gs.CurrentScore
                      or (innings == 2 and gs.FirstInningsScore or 0),
        Overs       = overString(gs.TotalBalls) .. " / " .. CRICKET.OVERS_PER_INNINGS .. ".0",
        Status      = "In Progress",
        QueueType   = gs.QueueType,
    })
end

-- ─── Toss Phase ───────────────────────────────────────────────────────────────

-- Conduct coin toss: the caller (matchId, player) made a call.
-- Server flips coin, determines winner, fires TossResult to both.
local function conductToss(matchId: string, caller: Player, call: string)
    local gs = _activeGames[matchId]
    if not gs or gs.Phase ~= Enums.MatchPhase.Toss then return end
    if gs.TossCallerDecided then return end  -- already decided
    gs.TossCallerDecided = true

    -- Coin flip
    local coinResult = (math.random() >= 0.5) and Enums.TossCall.Heads or Enums.TossCall.Tails
    local callerWon  = (call == coinResult)
    local tossWinner = callerWon and caller or (gs.Players[1] == caller and gs.Players[2] or gs.Players[1])

    gs.TossWinner = tossWinner
    gs.Phase      = Enums.MatchPhase.TossChoice

    -- Broadcast toss result with 3-second coin animation window
    local payload = {
        MatchId      = matchId,
        CoinResult   = coinResult,
        CallerName   = caller.DisplayName,
        CallerCall   = call,
        WinnerName   = tossWinner.DisplayName,
        CallerWon    = callerWon,
    }
    fireAll(matchId, tossResultRE, payload)

    print(("[CricketGameplayService] Toss: %s called %s, result %s. Winner: %s"):format(
        caller.Name, call, coinResult, tossWinner.Name))

    -- Auto-timeout: if toss winner doesn't choose in TOSS_CHOICE_TIMEOUT, default to Bat
    task.delay(CRICKET.TOSS_CHOICE_TIMEOUT, function()
        local gs2 = _activeGames[matchId]
        if gs2 and gs2.Phase == Enums.MatchPhase.TossChoice then
            print(("[CricketGameplayService] Toss choice timeout for match %s. Defaulting to Bat."):format(matchId))
            assignRoles(matchId, tossWinner, Enums.BattingRole.Batter)
        end
    end)
end

-- Assign batter / bowler roles and start first innings
function assignRoles(matchId: string, tossWinner: Player, choice: string)
    local gs = _activeGames[matchId]
    if not gs or gs.Phase ~= Enums.MatchPhase.TossChoice then return end
    if gs.RolesAssigned then return end
    gs.RolesAssigned = true

    local p1, p2 = gs.Players[1], gs.Players[2]
    local isBatFirst = (choice == Enums.BattingRole.Batter)

    if isBatFirst then
        gs.Batter = tossWinner
        gs.Bowler = (tossWinner == p1) and p2 or p1
    else
        gs.Bowler = tossWinner
        gs.Batter = (tossWinner == p1) and p2 or p1
    end

    gs.Phase = Enums.MatchPhase.FirstInnings
    gs.Innings = 1

    -- Teleport characters to their stance positions on the Stadium Pitch
    teleportCharacter(gs.Batter, BATTER_CF_END1)
    teleportCharacter(gs.Bowler, BOWLER_CF_END1)

    -- Broadcast initial state
    local statePayload = buildStatePayload(gs)
    fireAll(matchId, matchSyncRE, statePayload)

    -- Equip cricket bat for batter & cricket ball for bowler
    equipBat(gs.Batter)
    unequipBall(gs.Batter)
    equipBall(gs.Bowler)
    unequipBat(gs.Bowler)

    -- Play appropriate stances
    broadcastAnim(matchId, gs.Batter, Enums.AnimationType.BattingStance)
    broadcastAnim(matchId, gs.Bowler, Enums.AnimationType.BowlingStance)

    pushFeedUpdate(gs)

    -- Small delay then start the first ball
    task.delay(1.5, function()
        startBall(matchId)
    end)

    print(("[CricketGameplayService] Roles assigned: Batter=%s Bowler=%s. Starting innings 1."):format(
        gs.Batter.Name, gs.Bowler.Name))
end

-- ─── Ball Logic ───────────────────────────────────────────────────────────────

-- Start one ball: reset submissions, start countdown timer
function startBall(matchId: string)
    local gs = _activeGames[matchId]
    if not gs then return end
    if gs.Phase == Enums.MatchPhase.Finished then return end

    gs.TotalBalls = gs.TotalBalls + 1
    gs.BallSubmissions = {}
    gs.BallResolved    = false

    -- Ensure equipment is active for the current ball
    equipBat(gs.Batter)
    unequipBall(gs.Batter)
    equipBall(gs.Bowler)
    unequipBat(gs.Bowler)

    -- Broadcast stance animations
    broadcastAnim(matchId, gs.Batter, Enums.AnimationType.BattingStance)
    broadcastAnim(matchId, gs.Bowler, Enums.AnimationType.BowlingStance)

    -- Check active end for this ball's over
    local currentOver = math.floor((gs.TotalBalls - 1) / CRICKET.BALLS_PER_OVER) + 1
    local isEnd1      = (currentOver % 2 ~= 0)
    local batterCF    = isEnd1 and BATTER_CF_END1 or BATTER_CF_END2
    local bowlerCF    = isEnd1 and BOWLER_CF_END1 or BOWLER_CF_END2

    -- Reposition/teleport players when an over begins (or on ball 1)
    if gs.TotalBalls == 1 or ((gs.TotalBalls - 1) % CRICKET.BALLS_PER_OVER == 0) then
        teleportCharacter(gs.Batter, batterCF)
        teleportCharacter(gs.Bowler, bowlerCF)
    end

    -- Sync updated state before countdown
    fireAll(matchId, matchSyncRE, buildStatePayload(gs))

    -- Countdown: BALL_TIMER_SECONDS to BALL_TIMER_SECONDS
    local timerSeconds = CRICKET.BALL_TIMER_SECONDS
    local ballIndex    = gs.TotalBalls

    -- For solo test matches: bot automatically submits a random number after a 1-3s delay
    if gs.IsSoloTest then
        local realPlayer = typeof(gs.Players[1]) == "Instance" and gs.Players[1]:IsA("Player") and gs.Players[1] or gs.Players[2]
        local bot = gs.Players[1] == realPlayer and gs.Players[2] or gs.Players[1]
        local botSubmitDelay = math.random(1, 3)

        task.delay(botSubmitDelay, function()
            local gs2 = _activeGames[matchId]
            if not gs2 or gs2.BallResolved or gs2.TotalBalls ~= ballIndex then return end
            if not gs2.BallSubmissions[bot] then
                local botNum = math.random(CRICKET.MIN_NUMBER, CRICKET.MAX_NUMBER)
                gs2.BallSubmissions[bot] = botNum
                print(("[CricketGameplayService] Solo bot submitted %d for ball %d"):format(botNum, ballIndex))
                -- If real player has already submitted, resolve now!
                if gs2.BallSubmissions[realPlayer] then
                    resolveBall(matchId)
                end
            end
        end)
    end

    task.spawn(function()
        -- Fire the initial full-timer tick immediately so client shows number panel right away
        fireAll(matchId, countdownRE, {
            MatchId  = matchId,
            Seconds  = timerSeconds,
            BallNum  = ballIndex,
        })

        for i = timerSeconds, 1, -1 do
            task.wait(1)
            -- Check if ball was already resolved (both submitted before timer)
            local gs2 = _activeGames[matchId]
            if not gs2 or gs2.BallResolved or gs2.TotalBalls ~= ballIndex then return end

            -- Fire countdown tick to both players
            fireAll(matchId, countdownRE, {
                MatchId  = matchId,
                Seconds  = i - 1,
                BallNum  = ballIndex,
            })
        end

        -- Time's up — auto-submit for anyone who hasn't
        local gs3 = _activeGames[matchId]
        if not gs3 or gs3.BallResolved or gs3.TotalBalls ~= ballIndex then return end
        if CRICKET.AUTO_SUBMIT_RANDOM then
            for _, player in ipairs(gs3.Players) do
                if not gs3.BallSubmissions[player] then
                    local autoNum = math.random(CRICKET.MIN_NUMBER, CRICKET.MAX_NUMBER)
                    gs3.BallSubmissions[player] = autoNum
                    print(("[CricketGameplayService] Auto-submitted %d for %s"):format(
                        autoNum, typeof(player) == "Instance" and player.Name or (player.Name or "Bot")))
                end
            end
            resolveBall(matchId)
        end
    end)
end

-- A player submitted their number. Validate and store.
local function onNumberSubmit(player: Player, payload: any)
    if typeof(payload) ~= "table" then return end
    local matchId = tostring(payload.MatchId or "")
    local number  = tonumber(payload.Number)

    -- Basic validation
    if not matchId or matchId == "" then return end
    if not number then return end
    number = math.floor(number)
    if number < CRICKET.MIN_NUMBER or number > CRICKET.MAX_NUMBER then return end

    local gs = _activeGames[matchId]
    if not gs then return end
    if gs.Phase == Enums.MatchPhase.Finished then return end

    -- Verify player is in this match
    local isInMatch = false
    for _, p in ipairs(gs.Players) do
        if p == player then isInMatch = true break end
    end
    if not isInMatch then return end

    -- Don't allow double submission for the same ball
    if gs.BallSubmissions[player] then return end
    if gs.BallResolved then return end

    gs.BallSubmissions[player] = number
    print(("[CricketGameplayService] %s submitted %d for ball %d in match %s"):format(
        player.Name, number, gs.TotalBalls, matchId))

    -- If both players have submitted, resolve immediately
    local p1Sub = gs.BallSubmissions[gs.Players[1]]
    local p2Sub = gs.BallSubmissions[gs.Players[2]]
    if p1Sub and p2Sub then
        resolveBall(matchId)
    end
end

-- Resolve a ball: compare numbers, update score/wickets, fire BallResult
function resolveBall(matchId: string)
    local gs = _activeGames[matchId]
    if not gs or gs.BallResolved then return end
    gs.BallResolved = true

    local batter = gs.Batter
    local bowler = gs.Bowler
    local batterNum = gs.BallSubmissions[batter] or math.random(1, 6)
    local bowlerNum = gs.BallSubmissions[bowler] or math.random(1, 6)

    local isOut    = (batterNum == bowlerNum)
    local runsThis = isOut and 0 or batterNum

    -- Detect special run (six)
    local isSix = (not isOut and runsThis == 6)

    -- Remember old score for milestone detection
    local oldScore = gs.CurrentScore

    if isOut then
        gs.Wickets = gs.Wickets + 1
    else
        gs.CurrentScore = gs.CurrentScore + runsThis
    end

    -- Milestone detection
    local milestone = checkMilestone(oldScore, gs.CurrentScore)

    -- Determine commentary type
    local commentaryType = isOut and "Wicket" or (isSix and "Six" or "RunScored")

    -- Detect last ball of the match
    local isLastBall = (gs.TotalBalls == TOTAL_BALLS) or (gs.Innings == 2 and gs.CurrentScore >= gs.FirstInningsScore + 1)

    local ballSkin = "ball_white"
    local celebrationEffect = "effect_grand_fireworks"
    local pm = _G.ProfileManager
    if pm then
        if typeof(bowler) == "Instance" and bowler:IsA("Player") then
            local wp = pm.getProfile(bowler)
            if wp and wp.EquippedCosmetics and wp.EquippedCosmetics["BallSkin"] then
                ballSkin = wp.EquippedCosmetics["BallSkin"]
            end
        end
        local triggerPlayer = isOut and bowler or batter
        if typeof(triggerPlayer) == "Instance" and triggerPlayer:IsA("Player") then
            local tp = pm.getProfile(triggerPlayer)
            if tp and tp.EquippedCosmetics and tp.EquippedCosmetics["Celebration"] then
                celebrationEffect = tp.EquippedCosmetics["Celebration"]
            end
        end
    end

    -- Ball result payload — clients animate based on this
    local ballPayload = {
        MatchId           = matchId,
        BatterName        = batter.DisplayName,
        BowlerName        = bowler.DisplayName,
        BatterNumber      = batterNum,
        BowlerNumber      = bowlerNum,
        IsOut             = isOut,
        IsWicket          = isOut,        -- alias: explicit for animation system
        Runs              = runsThis,
        IsSix             = isSix,
        Fireworks         = isOut or isSix, -- trigger fireworks on 6 or wicket
        BallSkin          = ballSkin,
        CelebrationEffect = celebrationEffect,
        TotalScore        = gs.CurrentScore,
        Wickets           = gs.Wickets,
        Commentary        = commentaryType,
        Milestone         = milestone,
        IsLastBall        = isLastBall,
        BallNum           = gs.TotalBalls,
        Innings           = gs.Innings,
    }

    fireAll(matchId, ballResultRE, ballPayload)

    -- Animate players
    if isOut then
        broadcastAnim(matchId, batter, Enums.AnimationType.WicketReaction)
        broadcastAnim(matchId, bowler, Enums.AnimationType.Celebration)
    else
        broadcastAnim(matchId, batter, Enums.AnimationType.BatHit)
        broadcastAnim(matchId, bowler, Enums.AnimationType.Disappointed)
    end

    -- Update live feed
    pushFeedUpdate(gs)

    -- Check innings/match end conditions
    task.delay(3.5, function()  -- Wait for client animations and reveal to finish
        checkInningsEnd(matchId)
    end)
end

-- ─── Innings Management ───────────────────────────────────────────────────────

function checkInningsEnd(matchId: string)
    local gs = _activeGames[matchId]
    if not gs then return end

    local overLimit   = gs.TotalBalls >= TOTAL_BALLS
    local wicketLimit = gs.Wickets >= (CRICKET.MAX_WICKETS or 2)
    local chaseWon    = gs.Innings == 2 and gs.CurrentScore >= gs.FirstInningsScore + 1

    if chaseWon then
        -- Second innings: chase completed
        finishMatch(matchId, gs.Batter, false, { SpecialMoment = Enums.SpecialMoment.SuccessfulChase })
        return
    end

    -- Innings ends on over-limit OR wicket-limit (2 wickets = innings over)
    if overLimit or wicketLimit then
        if wicketLimit then
            print(("[CricketGameplayService] Innings %d ended: %d wickets taken."):format(
                gs.Innings, gs.Wickets))
        end
        if gs.Innings == 1 then
            startInningsBreak(matchId)
        else
            -- Innings 2 over: check who won
            if gs.CurrentScore > gs.FirstInningsScore then
                finishMatch(matchId, gs.Batter, false, nil)
            elseif gs.CurrentScore == gs.FirstInningsScore then
                finishMatch(matchId, nil, true, nil)  -- Draw (tie)
            else
                finishMatch(matchId, gs.Bowler, false, {
                    SpecialMoment = gs.FirstInningsScore <= CRICKET.LOW_SCORE_DEFENSE_THRESHOLD
                        and Enums.SpecialMoment.LowDefense or nil
                })
            end
        end
        return
    end

    -- Continue innings: next ball
    startBall(matchId)
end

function startInningsBreak(matchId: string)
    local gs = _activeGames[matchId]
    if not gs then return end

    gs.FirstInningsScore = gs.CurrentScore
    gs.Phase = Enums.MatchPhase.InningsBreak

    -- Broadcast innings break
    local breakPayload = {
        MatchId           = matchId,
        FirstInningsScore = gs.FirstInningsScore,
        FirstBatterName   = gs.Batter.DisplayName,
        Target            = gs.FirstInningsScore + 1,
        Duration          = CRICKET.INNINGS_BREAK_DURATION,
    }
    fireAll(matchId, inningsBreakRE, breakPayload)

    -- Update feed
    local feed = _G.LiveMatchFeedManager
    if feed then
        feed.updateFeed(matchId, {
            Player1Name = gs.Players[1] and gs.Players[1].DisplayName or "P1",
            Player2Name = gs.Players[2] and gs.Players[2].DisplayName or "P2",
            Score1      = gs.FirstInningsScore,
            Score2      = 0,
            Overs       = CRICKET.OVERS_PER_INNINGS .. ".0 / " .. CRICKET.OVERS_PER_INNINGS .. ".0",
            Status      = "Innings Break",
            QueueType   = gs.QueueType,
        })
    end

    print(("[CricketGameplayService] Innings 1 done. Score: %d. Starting break."):format(gs.FirstInningsScore))

    -- Swap roles for innings 2
    task.delay(CRICKET.INNINGS_BREAK_DURATION, function()
        local gs2 = _activeGames[matchId]
        if not gs2 then return end
        -- Swap batter and bowler
        local prevBatter = gs2.Batter
        gs2.Batter   = gs2.Bowler
        gs2.Bowler   = prevBatter
        -- Reset innings counters
        gs2.CurrentScore = 0
        gs2.Wickets      = 0
        gs2.TotalBalls   = 0
        gs2.Innings      = 2
        gs2.Phase        = Enums.MatchPhase.SecondInnings

        -- Teleport characters for 2nd innings (End 1)
        teleportCharacter(gs2.Batter, BATTER_CF_END1)
        teleportCharacter(gs2.Bowler, BOWLER_CF_END1)

        -- Equip cricket bat for new batter, unequip for previous, and equip ball for new bowler
        equipBat(gs2.Batter)
        unequipBall(gs2.Batter)
        equipBall(gs2.Bowler)
        unequipBat(gs2.Bowler)

        -- Re-broadcast stance animations
        broadcastAnim(matchId, gs2.Batter, Enums.AnimationType.BattingStance)
        broadcastAnim(matchId, gs2.Bowler, Enums.AnimationType.BowlingStance)

        -- Sync new state
        fireAll(matchId, matchSyncRE, buildStatePayload(gs2))

        task.delay(1.5, function()
            startBall(matchId)
        end)

        print(("[CricketGameplayService] Innings 2 started. Batter=%s chasing %d."):format(
            gs2.Batter.Name, gs2.FirstInningsScore + 1))
    end)
end

-- ─── Match End ────────────────────────────────────────────────────────────────

function finishMatch(matchId: string, winner: Player?, isDraw: boolean, extras: table?)
    local gs = _activeGames[matchId]
    if not gs then return end
    if gs.Phase == Enums.MatchPhase.Finished then return end
    gs.Phase = Enums.MatchPhase.Finished

    local duration = os.clock() - gs.StartTime
    local p1, p2   = gs.Players[1], gs.Players[2]

    -- ── Phase 8: Analytics ────────────────────────────────────────────────────
    local am = _G.AnalyticsManager
    if am then
        local isForfeit = extras and extras.Forfeit == true
        if isForfeit then
            -- Track the quitter
            local quitter = extras.Quitter
            if quitter and typeof(quitter) == "Instance" and quitter:IsA("Player") and quitter.Parent then
                am.track("MatchQuit", quitter)
            end
        end
        -- Track match completion for all non-bot participants
        for _, p in ipairs(gs.Players) do
            if typeof(p) == "Instance" and p:IsA("Player") and p.Parent then
                am.track("MatchCompleted", p)
                -- Queue-type breakdown for dashboard
                local qt = gs.QueueType or "Ranked"
                if qt == "Team2v2" then am.track("Team2v2Match", p)
                elseif qt == "Team3v3" then am.track("Team3v3Match", p)
                else am.track("RankedMatch", p) end
                -- Funnel: first / second match tracking
                local pm2 = _G.ProfileManager
                local profile = pm2 and pm2.getProfile(p)
                if profile then
                    local totalNow = (profile.TotalMatches or 0)
                    if totalNow <= 1 then am.track("FirstMatchComplete", p) end
                    if totalNow == 2 then am.track("SecondMatch",        p) end
                end
            end
        end
    end

    -- Unequip bats and balls from both players
    unequipBat(p1)
    unequipBall(p1)
    unequipBat(p2)
    unequipBall(p2)

    -- Determine who was the final batter / bowler for stats
    local finalScore = gs.CurrentScore
    local p1IsWinner = (winner == p1)
    local p2IsWinner = (winner == p2)

    -- Build per-player payloads
    local function makeResultPayload(player: Player): table
        local isWinner = (player == winner and not isDraw)
        local isQuitter = (extras and extras.Forfeit and extras.Quitter == player) or false
        local strikeRate = gs.TotalBalls > 0
            and math.floor((finalScore / gs.TotalBalls) * 100)
            or 0
        local runRate = gs.TotalBalls > 0
            and math.floor((finalScore / (gs.TotalBalls / 6)) * 10) / 10
            or 0
        return {
            MatchId       = matchId,
            IsWinner      = isWinner,
            IsDraw        = isDraw == true,
            IsPractice    = gs.IsSoloTest or gs.QueueType == "Practice",
            QueueType     = gs.QueueType,
            Forfeit       = extras and extras.Forfeit == true or false,
            IsQuitter     = isQuitter,
            QuitterName   = (extras and extras.Quitter and typeof(extras.Quitter) == "Instance" and extras.Quitter.DisplayName) or nil,
            WinnerName    = winner and winner.DisplayName or (isDraw and "Draw" or "No result"),
            Score1        = p1IsWinner and gs.FirstInningsScore or finalScore,
            Score2        = p2IsWinner and gs.FirstInningsScore or finalScore,
            -- Convenience for result screen
            YourScore     = (gs.Batter == player) and gs.CurrentScore or gs.FirstInningsScore,
            OpponentScore = (gs.Batter == player) and gs.FirstInningsScore or gs.CurrentScore,
            Wickets       = gs.Wickets,
            BallsPlayed   = gs.TotalBalls + (gs.Innings == 2 and TOTAL_BALLS or 0),
            StrikeRate    = strikeRate,
            RunRate       = runRate,
            Duration      = math.floor(duration),
            SpecialMoment = extras and extras.SpecialMoment or nil,
        }
    end

    -- Fire individual results
    if p1 and typeof(p1) == "Instance" and p1:IsA("Player") and p1.Parent then
        matchResultRE:FireClient(p1, makeResultPayload(p1))
    end
    if p2 and typeof(p2) == "Instance" and p2:IsA("Player") and p2.Parent then
        matchResultRE:FireClient(p2, makeResultPayload(p2))
    end

    -- Victory/defeat animations
    if winner and typeof(winner) == "Instance" and winner:IsA("Player") and winner.Parent then
        broadcastAnim(matchId, winner, Enums.AnimationType.Victory)
    end
    local loser = (winner == p1) and p2 or p1
    if loser and typeof(loser) == "Instance" and loser:IsA("Player") and loser.Parent then
        broadcastAnim(matchId, loser, Enums.AnimationType.Defeat)
    end

    -- ─── Phase 4 Progression Hook: Process Rewards & Stats ──────────────────
    -- Stats per player (correct attribution):
    --   Innings 1: gs.Batter batted (scored gs.FirstInningsScore), gs.Bowler bowled (took gs.Wickets)
    --   Innings 2: roles swapped — original bowler now bats (scored gs.CurrentScore)
    --             The wickets in gs.Wickets are from the CURRENT innings' bowler
    -- After innings 2 ends, gs.Batter = innings-2 batter, gs.Bowler = innings-2 bowler.
    local rm = _G.RewardManager
    if rm then
        local totalBalls = gs.TotalBalls + (gs.Innings == 2 and TOTAL_BALLS or 0)

        -- Innings-2 batter scored gs.CurrentScore; innings-1 batter scored gs.FirstInningsScore
        -- gs.Wickets are from the current (innings-2) bowler only
        -- In a single-innings finish (e.g. chase during innings 2):
        --   gs.Batter = person who just chased, gs.Bowler = original innings-1 batter

        -- Determine each player's runs and wickets taken
        local p1Runs, p1Wickets, p2Runs, p2Wickets
        if gs.Innings == 1 then
            -- Match ended during innings 1 (rare: both over & wicket limit simultaneously)
            p1Runs    = (gs.Batter == p1) and gs.CurrentScore or 0
            p1Wickets = (gs.Bowler == p1) and gs.Wickets or 0
            p2Runs    = (gs.Batter == p2) and gs.CurrentScore or 0
            p2Wickets = (gs.Bowler == p2) and gs.Wickets or 0
        else
            -- Innings 2: each player has batted exactly once
            -- gs.Batter/gs.Bowler now refer to innings-2 roles
            -- innings-1 batter = current gs.Bowler (roles were swapped in startInningsBreak)
            local innings1Batter = gs.Bowler  -- now bowling in innings 2
            local innings2Batter = gs.Batter  -- batting in innings 2

            p1Runs    = (innings2Batter == p1) and gs.CurrentScore
                        or (innings1Batter == p1) and gs.FirstInningsScore or 0
            p1Wickets = (gs.Bowler == p1) and gs.Wickets or 0  -- innings-2 wickets

            p2Runs    = (innings2Batter == p2) and gs.CurrentScore
                        or (innings1Batter == p2) and gs.FirstInningsScore or 0
            p2Wickets = (gs.Bowler == p2) and gs.Wickets or 0  -- innings-2 wickets
        end

        local isPractice = gs.IsSoloTest or gs.QueueType == "Practice"
        local baseExtras = {
            IsPractice = isPractice,
            QueueType  = gs.QueueType,
            Forfeit    = extras and extras.Forfeit == true or false,
        }

        if p1 and typeof(p1) == "Instance" and p1:IsA("Player") and p1.Parent then
            local p1Extras = {
                IsPractice = isPractice,
                QueueType  = gs.QueueType,
                Forfeit    = baseExtras.Forfeit,
                IsQuitter  = (extras and extras.Forfeit and extras.Quitter == p1) or false,
            }
            rm.processPlayerMatchReward(p1, p1 == winner, isDraw, p1Runs, p1Wickets, totalBalls, p1Extras)
        end
        if p2 and typeof(p2) == "Instance" and p2:IsA("Player") and p2.Parent then
            local p2Extras = {
                IsPractice = isPractice,
                QueueType  = gs.QueueType,
                Forfeit    = baseExtras.Forfeit,
                IsQuitter  = (extras and extras.Forfeit and extras.Quitter == p2) or false,
            }
            rm.processPlayerMatchReward(p2, p2 == winner, isDraw, p2Runs, p2Wickets, totalBalls, p2Extras)
        end
    end

    -- Update feed
    local feed = _G.LiveMatchFeedManager
    if feed then
        local statusStr = isDraw and "Match Tied!" or
            ((winner and winner.DisplayName or "Unknown") .. " Won!")
        feed.updateFeed(matchId, {
            Player1Name = p1 and p1.DisplayName or "P1",
            Player2Name = p2 and p2.DisplayName or "P2",
            Score1      = finalScore,
            Score2      = gs.FirstInningsScore,
            Overs       = CRICKET.OVERS_PER_INNINGS .. ".0 / " .. CRICKET.OVERS_PER_INNINGS .. ".0",
            Status      = statusStr,
            QueueType   = gs.QueueType,
        })
    end

    print(("[CricketGameplayService] Match %s ended. Winner: %s. Duration: %ds"):format(
        matchId,
        winner and winner.Name or (isDraw and "Draw" or "None"),
        math.floor(duration)
    ))

    -- Return players to lobby spawn position
    teleportCharacter(p1, LOBBY_SPAWN_CF)
    teleportCharacter(p2, LOBBY_SPAWN_CF)

    local isPractice = gs.IsSoloTest or gs.QueueType == "Practice"
    if isPractice then
        local psm = _G.PlayerStateManager
        if psm then
            for _, p in ipairs({ p1, p2 }) do
                if p and typeof(p) == "Instance" and p:IsA("Player") and p.Parent then
                    psm.resetToIdle(p)
                end
            end
        end
        local notifyRE = Events:WaitForChild(Enums.RemoteEvent.NotificationPush, 5) :: RemoteEvent?
        if notifyRE and p1 and typeof(p1) == "Instance" and p1:IsA("Player") and p1.Parent then
            notifyRE:FireClient(p1, {
                Title = "Practice Complete",
                Body  = "Welcome back to the Lobby!",
                Icon  = "🎯",
                Color = Color3.fromRGB(60, 200, 90),
            })
        end
    end

    -- Hand off to MatchManager for cleanup (Play Again / Return to Lobby flow)
    task.delay(CRICKET.RESULT_DISPLAY_DURATION, function()
        local mm = _G.MatchManager
        if mm then
            mm.endMatch(matchId, winner, isDraw)
        end
        _activeGames[matchId] = nil

        -- Auto-reset players who haven't responded to Play Again prompt
        local PLAY_AGAIN_GRACE = isPractice and 2 or 30  -- faster cleanup for practice
        task.delay(PLAY_AGAIN_GRACE, function()
            local psm = _G.PlayerStateManager
            if psm then
                for _, p in ipairs({ p1, p2 }) do
                    if p and typeof(p) == "Instance" and p:IsA("Player") and p.Parent then
                        if psm.getState(p) == Enums.PlayerState.InMatch then
                            psm.resetToIdle(p)
                            print(("[CricketGameplayService] Auto-reset %s from InMatch → Idle"):format(p.Name))
                        end
                    end
                end
            end
        end)
    end)
end

-- ─── Disconnect Handling ──────────────────────────────────────────────────────
Players.PlayerRemoving:Connect(function(player: Player)
    for matchId, gs in pairs(_activeGames) do
        local inThisMatch = false
        for _, p in ipairs(gs.Players) do
            if p == player then inThisMatch = true break end
        end
        if inThisMatch and gs.Phase ~= Enums.MatchPhase.Finished then
            local remaining = (gs.Players[1] == player) and gs.Players[2] or gs.Players[1]
            print(("[CricketGameplayService] %s disconnected from match %s. %s wins."):format(
                player.Name, matchId, remaining and remaining.Name or "nobody"))

            -- Notify remaining player
            if remaining and typeof(remaining) == "Instance" and remaining:IsA("Player") and remaining.Parent then
                local notifyRE = Events:WaitForChild(Enums.RemoteEvent.NotificationPush, 5) :: RemoteEvent?
                if notifyRE then
                    notifyRE:FireClient(remaining, {
                        Title = "Opponent Disconnected",
                        Body  = "Your opponent left the match. You win!",
                        Icon  = "🏏",
                    })
                end
            end

            finishMatch(matchId, remaining, false, nil)
            break
        end
    end
end)

-- ─── Incoming Remote Handlers ─────────────────────────────────────────────────

tossRequestRE.OnServerEvent:Connect(function(player: Player, payload: any)
    if typeof(payload) ~= "table" then return end
    local matchId = tostring(payload.MatchId or "")
    local call    = payload.Call  -- "Heads" or "Tails"
    if call ~= Enums.TossCall.Heads and call ~= Enums.TossCall.Tails then return end

    local gs = _activeGames[matchId]
    if not gs then return end

    -- In regular matches: only Player1 calls the toss.
    -- In solo tests: realPlayer is Players[1], bot is Players[2] — same rule applies,
    -- but we explicitly allow the solo test player regardless.
    local isSoloTest = gs.IsSoloTest == true
    if not isSoloTest and gs.Players[1] ~= player then return end
    if isSoloTest and gs.Players[1] ~= player then return end

    conductToss(matchId, player, call)

    -- Solo test only: after conductToss decides the winner, handle bot-win automatically.
    -- If the player won, they see the Bat/Bowl choice UI (TossChoiceRequest flow is unchanged).
    -- If the bot won, auto-assign a RANDOM role after a short "thinking" delay.
    if isSoloTest then
        task.delay(CRICKET.TOSS_FLIP_DURATION + 1.5, function()
            local gs2 = _activeGames[matchId]
            if not gs2 or gs2.Phase ~= Enums.MatchPhase.TossChoice then return end
            if gs2.RolesAssigned then return end

            local realPlayer = player  -- the real Roblox Player
            local bot        = gs2.Players[1] == realPlayer and gs2.Players[2] or gs2.Players[1]

            if gs2.TossWinner ~= realPlayer then
                -- Bot won — pick a random role
                local botChoice = (math.random() >= 0.5)
                    and Enums.BattingRole.Batter
                    or  Enums.BattingRole.Bowler

                local choseStr = (botChoice == Enums.BattingRole.Batter) and "BAT" or "BOWL"
                tossResultRE:FireClient(realPlayer, {
                    MatchId    = matchId,
                    CoinResult = "",
                    CallerName = bot.DisplayName,
                    CallerCall = "",
                    WinnerName = bot.DisplayName,
                    CallerWon  = false,
                    BotChose   = choseStr,  -- extra field for client display
                })

                assignRoles(matchId, bot, botChoice)

            else
                -- Player won the toss — they will choose via TossChoiceRequest.
                -- Fallback: if player doesn't choose within timeout, auto-assign Bat.
                task.delay(CRICKET.TOSS_CHOICE_TIMEOUT, function()
                    local gs3 = _activeGames[matchId]
                    if gs3 and gs3.Phase == Enums.MatchPhase.TossChoice and not gs3.RolesAssigned then
                        assignRoles(matchId, realPlayer, Enums.BattingRole.Batter)
                    end
                end)
            end
        end)
    end
end)

tossChoiceRE.OnServerEvent:Connect(function(player: Player, payload: any)
    if typeof(payload) ~= "table" then return end
    local matchId = tostring(payload.MatchId or "")
    local choice  = payload.Choice  -- "Batter" or "Bowler"
    if choice ~= Enums.BattingRole.Batter and choice ~= Enums.BattingRole.Bowler then return end

    local gs = _activeGames[matchId]
    if not gs then return end

    -- Only toss winner can choose
    if gs.TossWinner ~= player then return end

    assignRoles(matchId, player, choice)
end)

numberSubmitRE.OnServerEvent:Connect(onNumberSubmit)

-- ─── Forfeit / Quit Match Handling ──────────────────────────────────────────
local function onForfeitMatch(player: Player, payload: any)
    if typeof(payload) ~= "table" then payload = {} end
    local matchId = tostring(payload.MatchId or "")

    -- Anti-Spam: Rate limit per player
    local now = os.clock()
    if now - (_lastForfeitAction[player] or 0) < 0.5 then
        return
    end
    _lastForfeitAction[player] = now

    -- Retrieve game state, searching active matches if matchId is empty or invalid
    local gs = (matchId ~= "") and _activeGames[matchId] or nil
    if not gs then
        for mId, activeGs in pairs(_activeGames) do
            if activeGs.Phase ~= Enums.MatchPhase.Finished then
                for _, p in ipairs(activeGs.Players) do
                    if p == player then
                        gs = activeGs
                        matchId = mId
                        break
                    end
                end
            end
            if gs then break end
        end
    end

    if not gs then return end
    if gs.Phase == Enums.MatchPhase.Finished then return end

    -- Unequip bat and ball immediately
    unequipBat(player)
    unequipBall(player)

    local psm = _G.PlayerStateManager
    local opponent = (gs.Players[1] == player) and gs.Players[2] or gs.Players[1]

    print(("[CricketGameplayService] %s forfeited match %s"):format(player.Name, matchId))

    -- Notify Quitter
    local notifyRE = Events:WaitForChild(Enums.RemoteEvent.NotificationPush, 5) :: RemoteEvent?
    if notifyRE then
        notifyRE:FireClient(player, {
            Title = "Match Forfeited",
            Body  = "You left the match.",
            Icon  = "🚪",
            Color = Color3.fromRGB(220, 60, 60),
        })
    end

    -- If Solo Test
    if gs.IsSoloTest then
        gs.Phase = Enums.MatchPhase.Finished
        teleportCharacter(player, LOBBY_SPAWN_CF)
        if psm then psm.resetToIdle(player) end

        -- Send forfeit result to solo player
        matchResultRE:FireClient(player, {
            MatchId       = matchId,
            IsWinner      = false,
            IsDraw        = false,
            Forfeit       = true,
            IsQuitter     = true,
            QuitterName   = player.DisplayName,
            WinnerName    = "🤖 CPU",
            Score1        = gs.CurrentScore,
            Score2        = gs.FirstInningsScore,
            YourScore     = gs.CurrentScore,
            OpponentScore = gs.FirstInningsScore,
            Wickets       = gs.Wickets,
            BallsPlayed   = gs.TotalBalls,
            StrikeRate    = 0,
            RunRate       = 0,
            Duration      = math.floor(os.clock() - gs.StartTime),
        })

        -- Record loss in stats & give participation rewards (0 XP / 0 Coins)
        local rm = _G.RewardManager
        if rm then
            rm.processPlayerMatchReward(player, false, false, gs.CurrentScore, 0, gs.TotalBalls, { Forfeit = true, IsQuitter = true, IsPractice = true })
        end

        _activeGames[matchId] = nil
        return
    end

    -- Regular 2-Player Match
    if opponent and typeof(opponent) == "Instance" and opponent:IsA("Player") and opponent.Parent then
        if notifyRE then
            notifyRE:FireClient(opponent, {
                Title = "Opponent Forfeited!",
                Body  = player.DisplayName .. " left the match. You win!",
                Icon  = "🏆",
                Color = Color3.fromRGB(60, 200, 90),
            })
        end
    end

    -- Immediately return quitter to lobby
    teleportCharacter(player, LOBBY_SPAWN_CF)
    if psm then
        psm.resetToIdle(player)
    end

    -- Finish match with opponent as winner
    finishMatch(matchId, opponent, false, {
        Forfeit = true,
        Quitter = player,
    })
end

forfeitMatchRE.OnServerEvent:Connect(onForfeitMatch)

-- ─── Public API ───────────────────────────────────────────────────────────────
local CricketGameplayService = {}

--- Entry point called by MatchManager.initializeMatch()
---@param matchRecord table  — the matchRecord from MatchManager
function CricketGameplayService.startMatch(matchRecord: table)
    local matchId  = matchRecord.MatchId
    local p1       = matchRecord.Player1
    local p2       = matchRecord.Player2
    local queueType= matchRecord.QueueType or "Casual"

    if not p1 or not p2 then
        warn("[CricketGameplayService] Cannot start match — missing players for", matchId)
        return
    end

    -- Build initial game state
    local gs = {
        MatchId           = matchId,
        QueueType         = queueType,
        Players           = { p1, p2 },
        Phase             = Enums.MatchPhase.Intro,
        Innings           = 1,
        TotalBalls        = 0,
        CurrentScore      = 0,
        Wickets           = 0,
        FirstInningsScore = 0,
        Batter            = nil :: Player?,
        Bowler            = nil :: Player?,
        TossWinner        = nil :: Player?,
        TossCallerDecided = false,
        RolesAssigned     = false,
        BallSubmissions   = {},
        BallResolved      = false,
        StartTime         = os.clock(),
    }
    _activeGames[matchId] = gs

    -- Teleport players to Stadium pitch area
    teleportCharacter(p1, STADIUM_PITCH_CF)
    teleportCharacter(p2, STADIUM_PITCH_CF)

    -- Step 1: Player Intro screen (with real profile stats)
    local pm = _G.ProfileManager
    local rm_ranked = _G.RankedManager

    local p1Profile = (pm and typeof(p1) == "Instance" and p1:IsA("Player")) and pm.getProfile(p1) or nil
    local p2Profile = (pm and typeof(p2) == "Instance" and p2:IsA("Player")) and pm.getProfile(p2) or nil

    local p1Rank = (rm_ranked and typeof(p1) == "Instance" and p1:IsA("Player") and rm_ranked.getPlayerRankTier) and rm_ranked.getPlayerRankTier(p1) or "Rookie"
    local p2Rank = (rm_ranked and typeof(p2) == "Instance" and p2:IsA("Player") and rm_ranked.getPlayerRankTier) and rm_ranked.getPlayerRankTier(p2) or "Rookie"

    local p1Level = p1Profile and (p1Profile.Level or 1) or 1
    local p2Level = p2Profile and (p2Profile.Level or 1) or 1

    local p1Wins = p1Profile and (p1Profile.Wins or 0) or 0
    local p2Wins = p2Profile and (p2Profile.Wins or 0) or 0

    local introPayload = {
        MatchId      = matchId,
        Player1Name  = p1.DisplayName,
        Player2Name  = p2.DisplayName,
        Player1Id    = p1.UserId,
        Player2Id    = p2.UserId,
        Player1Rank  = p1Rank,
        Player2Rank  = p2Rank,
        Player1Level = p1Level,
        Player2Level = p2Level,
        Player1Wins  = p1Wins,
        Player2Wins  = p2Wins,
        QueueType    = queueType,
        Duration     = CRICKET.INTRO_DURATION,
    }
    fireAll(matchId, matchIntroRE, introPayload)

    print(("[CricketGameplayService] Match %s started. Intro screen (%ds)."):format(
        matchId, CRICKET.INTRO_DURATION))

    -- Step 2: After intro → start toss
    task.delay(CRICKET.INTRO_DURATION + 0.5, function()
        local gs2 = _activeGames[matchId]
        if not gs2 or gs2.Phase ~= Enums.MatchPhase.Intro then return end
        gs2.Phase = Enums.MatchPhase.Toss

        -- Sync state so clients know we are in toss phase
        fireAll(matchId, matchSyncRE, buildStatePayload(gs2))

        print(("[CricketGameplayService] Match %s entering toss phase."):format(matchId))
        -- TossRequest remote is now open; Player1 can call it
    end)
end

--- Get the game state for a match (used by other server scripts)
---@param matchId string
---@return table?
function CricketGameplayService.getGameState(matchId: string): table?
    return _activeGames[matchId]
end

--- Force-end a match externally (e.g. admin kick)
---@param matchId string
---@param winner Player?
function CricketGameplayService.forceEnd(matchId: string, winner: Player?)
    finishMatch(matchId, winner, winner == nil, nil)
end

-- ─── Solo Test Mode (Development Only) ───────────────────────────────────────
--[[
    HOW TO USE:
      In the Studio Server console, run:
        _G.CricketGameplayService.startSoloTest(game.Players:GetPlayers()[1])

      OR set GameConfig.CRICKET.AUTO_SOLO_TEST = true to have it trigger
      automatically when a single player joins the server.

    WHAT IT DOES:
      Creates a fake match with one real player and an AI "bot".
      The bot auto-calls the toss, picks Bowl (so you bat first), and
      submits a random number 1-6 for every ball. Full match runs to
      completion with all UI, sounds, and crowd reactions working.
--]]

--- A fake player proxy used as the AI opponent in solo test matches.
--- It has a Name/DisplayName but no actual character or client.
local function makeBotProxy(name: string): table
    return {
        Name         = name,
        DisplayName  = name,
        UserId       = -1,
        Parent       = game,  -- truthy "exists" check
        Character    = nil,
    }
end

--- Override fireAll to only fire to real Players (skip bot proxy)
local function fireRealPlayers(matchId: string, re: RemoteEvent, payload: any)
    local gs = _activeGames[matchId]
    if not gs then return end
    for _, player in ipairs(gs.Players) do
        -- Only fire to real Roblox Player instances
        if typeof(player) == "Instance" and player:IsA("Player") and player.Parent then
            re:FireClient(player, payload)
        end
    end
end

--- Start a solo test match for a single real player against an AI bot.
--- The bot batches as P2, uses the same game state table, but its
--- "submissions" are injected server-side after a short delay.
---@param realPlayer Player
function CricketGameplayService.startSoloTest(realPlayer: Player)
    if not realPlayer or not realPlayer:IsA("Player") then
        warn("[CricketGameplayService] startSoloTest requires a real Player.")
        return
    end

    local matchId = "SOLO_" .. realPlayer.Name .. "_" .. tostring(os.time())
    local bot     = makeBotProxy("🤖 CPU")

    print(("[CricketGameplayService] Solo test started for %s (matchId: %s)"):format(
        realPlayer.Name, matchId))

    -- Build game state (P1 = real player, P2 = bot)
    local gs = {
        MatchId           = matchId,
        QueueType         = "Practice",
        Players           = { realPlayer, bot },
        Phase             = Enums.MatchPhase.Intro,
        Innings           = 1,
        TotalBalls        = 0,
        CurrentScore      = 0,
        Wickets           = 0,
        FirstInningsScore = 0,
        Batter            = nil,
        Bowler            = nil,
        TossWinner        = nil,
        TossCallerDecided = false,
        RolesAssigned     = false,
        BallSubmissions   = {},
        BallResolved      = false,
        StartTime         = os.clock(),
        IsSoloTest        = true,  -- flag so helpers skip bot for remotes
    }
    _activeGames[matchId] = gs

    -- Teleport real player to Stadium pitch area
    teleportCharacter(realPlayer, STADIUM_PITCH_CF)

    -- Wrapper: fire intro only to real player (with real profile stats)
    local pm = _G.ProfileManager
    local rm_ranked = _G.RankedManager
    local p1Profile = (pm and typeof(realPlayer) == "Instance" and realPlayer:IsA("Player")) and pm.getProfile(realPlayer) or nil
    local p1Rank = (rm_ranked and rm_ranked.getPlayerRankTier and rm_ranked.getPlayerRankTier(realPlayer)) or "Rookie"
    local p1Level = p1Profile and (p1Profile.Level or 1) or 1
    local p1Wins = p1Profile and (p1Profile.Wins or 0) or 0

    matchIntroRE:FireClient(realPlayer, {
        MatchId      = matchId,
        Player1Name  = realPlayer.DisplayName,
        Player2Name  = bot.DisplayName,
        Player1Id    = realPlayer.UserId,
        Player2Id    = bot.UserId,
        Player1Rank  = p1Rank,
        Player2Rank  = "CPU Bot",
        Player1Level = p1Level,
        Player2Level = 1,
        Player1Wins  = p1Wins,
        Player2Wins  = 0,
        QueueType    = "Practice",
        Duration     = CRICKET.INTRO_DURATION,
    })

    -- After intro: transition to Toss phase — player picks Heads/Tails in the UI.
    -- The TossRequest handler will call conductToss when the player calls.
    -- If the bot wins the toss, the TossRequest handler auto-assigns roles randomly.
    task.delay(CRICKET.INTRO_DURATION + 0.5, function()
        local gs2 = _activeGames[matchId]
        if not gs2 then return end
        gs2.Phase = Enums.MatchPhase.Toss
        matchSyncRE:FireClient(realPlayer, buildStatePayload(gs2))
        -- Player now sees Heads / Tails buttons — waiting for their call.
    end)
end

-- ─── Auto Solo Test on Single-Player Join ────────────────────────────────────
-- Set CRICKET.AUTO_SOLO_TEST = true in GameConfig to enable
if GameConfig.CRICKET.AUTO_SOLO_TEST then
    Players.PlayerAdded:Connect(function(player: Player)
        -- Only trigger if exactly 1 player (solo dev session)
        task.delay(3, function()
            if #Players:GetPlayers() == 1 then
                print(("[CricketGameplayService] AUTO_SOLO_TEST: Starting solo test for %s"):format(player.Name))
                CricketGameplayService.startSoloTest(player)
            end
        end)
    end)
end

-- Self-register
_G.CricketGameplayService = CricketGameplayService

print("[CricketGameplayService] Online. Ball-by-ball cricket engine ready.")

