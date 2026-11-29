--[[
    MatchHUDController.client.lua
    ══════════════════════════════════════════════════════════════════
    Phase 3: Professional broadcast-style in-match GUI builder + updater.

    WHY THIS MODULE EXISTS:
      Builds all in-match ScreenGuis entirely via code so no Roblox
      Studio GUI objects need to be pre-placed. Handles:

        • Player Introduction VS Screen
        • Coin Toss screen (with animated coin, Heads/Tails buttons)
        • Toss winner's Bat / Bowl choice screen
        • Broadcast scoreboard bar (top of screen)
        • Ball indicator dots (over tracker)
        • Number Selection panel (1-6 buttons + timer ring + countdown)
        • Commentary ticker (delegates to CommentarySystem)
        • Innings Break screen
        • Winner / Results screen (final stats + Play Again / Return)

    HOW IT CONNECTS:
      MatchController calls MatchHUDController.init() on startup.
      MatchController then calls specific show/update methods in
      response to SignalBus events from the server.

    DESIGN:
      Dark theme (#0A0A12) with gold (#FFD700) accents.
      All animations use TweenUtil presets for consistency.
      Number buttons use hover + click micro-animations.

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > MatchHUDController
    Type: ModuleScript (required by MatchController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local Players            = game:GetService("Players")
local TweenService       = game:GetService("TweenService")
local UserInputService   = game:GetService("UserInputService")
local RunService         = game:GetService("RunService")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local GameConfig  = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local TweenUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

-- ─── Theme ────────────────────────────────────────────────────────────────────
local C = {
    BG         = Color3.fromRGB(  8,  8, 18),
    BG2        = Color3.fromRGB( 14, 14, 30),
    Gold       = Color3.fromRGB(255, 215,  0),
    GoldDark   = Color3.fromRGB(200, 155,  0),
    White      = Color3.fromRGB(255, 255, 255),
    Red        = Color3.fromRGB(220,  60,  60),
    Green      = Color3.fromRGB( 60, 200,  90),
    Blue       = Color3.fromRGB( 60, 140, 255),
    Grey       = Color3.fromRGB(130, 130, 150),
    Transparent= Color3.fromRGB(255, 255, 255),
}

local FONT_TITLE = Enum.Font.GothamBold
local FONT_BODY  = Enum.Font.Gotham
local FONT_NUM   = Enum.Font.GothamBlack

-- ─── GUI Containers ───────────────────────────────────────────────────────────
local _root:          ScreenGui?  = nil
local _introFrame:    Frame?      = nil
local _tossFrame:     Frame?      = nil
local _tossChoiceFrame:Frame?     = nil
local _scorebarFrame: Frame?      = nil
local _ballDots:      Frame?      = nil
local _numberPanel:   Frame?      = nil
local _commentaryLabel:TextLabel? = nil
local _inningsFrame:  Frame?      = nil
local _resultFrame:   Frame?      = nil

-- Current state
local _currentMatchId = ""
local _localRole      = ""  -- "Batter" or "Bowler" for this player
local _selectedNumber = 0
local _numberLocked   = false
local _revealToken    = 0
local _timerConn:RBXScriptConnection? = nil

-- ─── GUI Factory Helpers ───────────────────────────────────────────────────────

local function frame(parent, name, size, pos, color, alpha, zindex)
    local f           = Instance.new("Frame")
    f.Name            = name or "Frame"
    f.Size            = size or UDim2.new(1, 0, 1, 0)
    f.Position        = pos  or UDim2.new(0, 0, 0, 0)
    f.BackgroundColor3= color or C.BG
    f.BackgroundTransparency = alpha or 0
    if zindex then f.ZIndex = zindex end
    f.BorderSizePixel = 0
    f.Parent          = parent
    return f
end

local function label(parent, name, text, size, pos, color, fontSize, font, alpha, zindex)
    local l         = Instance.new("TextLabel")
    l.Name          = name or "Label"
    l.Size          = size or UDim2.new(1, 0, 0, 30)
    l.Position      = pos  or UDim2.new(0, 0, 0, 0)
    l.Text          = text or ""
    l.TextColor3    = color or C.White
    l.TextSize      = fontSize or 18
    l.Font          = font   or FONT_BODY
    l.BackgroundTransparency = alpha == nil and 1 or alpha
    l.BackgroundColor3 = C.BG
    if zindex then l.ZIndex = zindex end
    l.TextXAlignment = Enum.TextXAlignment.Center
    l.TextYAlignment = Enum.TextYAlignment.Center
    l.Parent         = parent
    return l
end

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = parent
    return c
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color     = color or C.Gold
    s.Thickness = thickness or 1.5
    s.Parent    = parent
    return s
end

local function gradient(parent, col0, col1, rotation)
    local g = Instance.new("UIGradient")
    g.Color    = ColorSequence.new(col0, col1)
    g.Rotation = rotation or 90
    g.Parent   = parent
    return g
end

local function button(parent, name, text, size, pos, bgColor, textColor, fontSize)
    local b            = Instance.new("TextButton")
    b.Name             = name or "Btn"
    b.Size             = size or UDim2.new(0, 120, 0, 44)
    b.Position         = pos  or UDim2.new(0.5, -60, 0.5, -22)
    b.Text             = text or "Button"
    b.TextColor3       = textColor or C.BG
    b.TextSize         = fontSize or 18
    b.Font             = FONT_TITLE
    b.BackgroundColor3 = bgColor or C.Gold
    b.BorderSizePixel  = 0
    b.AutoButtonColor  = false
    b.Parent           = parent
    corner(b, 10)
    -- Hover + click micro-animations
    b.MouseEnter:Connect(function()
        TweenUtil.play(b, "Spring", { Size = size and
            UDim2.new(size.X.Scale, size.X.Offset + 6, size.Y.Scale, size.Y.Offset + 4)
            or UDim2.new(0, 126, 0, 48) })
    end)
    b.MouseLeave:Connect(function()
        TweenUtil.play(b, "Spring", { Size = size or UDim2.new(0, 120, 0, 44) })
    end)
    b.MouseButton1Down:Connect(function()
        TweenUtil.play(b, "Spring", { Size = size and
            UDim2.new(size.X.Scale, size.X.Offset - 4, size.Y.Scale, size.Y.Offset - 2)
            or UDim2.new(0, 116, 0, 42), BackgroundTransparency = 0.2 })
    end)
    b.MouseButton1Up:Connect(function()
        TweenUtil.play(b, "Spring", { Size = size or UDim2.new(0, 120, 0, 44), BackgroundTransparency = 0 })
    end)
    return b
end

-- ─── Root ScreenGui ───────────────────────────────────────────────────────────

local function ensureRoot()
    if _root and _root.Parent then
        _root.Enabled = true
        return _root
    end
    local sg = Instance.new("ScreenGui")
    sg.Name           = "MatchHUD"
    sg.ResetOnSpawn   = false
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.DisplayOrder   = 100   -- above LobbyHUD (10) and all other overlay GUIs
    sg.IgnoreGuiInset = true  -- full-screen coverage
    sg.Enabled        = true
    sg.Parent         = PlayerGui
    _root = sg
    return sg
end

-- ─── Player Introduction Screen ───────────────────────────────────────────────

local function buildIntroScreen(data: table)
    local root = ensureRoot()
    if _introFrame then _introFrame:Destroy() end

    local f = frame(root, "IntroScreen", UDim2.new(1, 0, 1, 0),
        UDim2.new(0, 0, 0, 0), C.BG, 0, 10)
    _introFrame = f
    gradient(f, Color3.fromRGB(5, 5, 20), Color3.fromRGB(15, 8, 35))

    -- Title
    local titleLbl = label(f, "Title", "HAND CRICKET ARENA",
        UDim2.new(1, 0, 0, 50), UDim2.new(0, 0, 0.08, 0),
        C.Gold, 28, FONT_TITLE)
    titleLbl.TextStrokeTransparency = 0.6
    titleLbl.TextStrokeColor3 = C.GoldDark

    -- VS separator
    local vsLbl = label(f, "VS", "VS",
        UDim2.new(0, 80, 0, 60), UDim2.new(0.5, -40, 0.5, -30),
        C.Gold, 48, FONT_NUM)
    vsLbl.BackgroundTransparency = 1
    -- Pulsing VS
    TweenUtil.pulse(vsLbl, "TextStrokeTransparency", 0.3, 0.8, 1.2)

    -- Player 1 card (left)
    local p1Card = frame(f, "P1Card",
        UDim2.new(0.35, 0, 0.45, 0),
        UDim2.new(0.05, 0, 0.3, 0),
        C.BG2, 0)
    corner(p1Card, 16)
    stroke(p1Card, C.Blue, 2)
    gradient(p1Card, C.BG2, Color3.fromRGB(12, 30, 60), 135)

    local p1Rank  = data.Player1Rank or "Rookie"
    local p1Level = data.Player1Level or 1
    local p1Wins  = data.Player1Wins or 0

    local p2Rank  = data.Player2Rank or (data.QueueType == "Practice" and "CPU Bot" or "Rookie")
    local p2Level = data.Player2Level or 1
    local p2Wins  = data.Player2Wins or 0

    label(p1Card, "P1Name", data.Player1Name or "Player 1",
        UDim2.new(1, -20, 0, 44), UDim2.new(0, 10, 0.1, 0),
        C.White, 22, FONT_TITLE)
    label(p1Card, "P1Rank", "🏅 " .. tostring(p1Rank),
        UDim2.new(1, -20, 0, 28), UDim2.new(0, 10, 0.35, 0),
        C.Grey, 15, FONT_BODY)
    label(p1Card, "P1Level", "⭐ Level " .. tostring(p1Level),
        UDim2.new(1, -20, 0, 28), UDim2.new(0, 10, 0.52, 0),
        C.Grey, 15, FONT_BODY)
    label(p1Card, "P1Wins", "🏏 " .. tostring(p1Wins) .. " Wins",
        UDim2.new(1, -20, 0, 28), UDim2.new(0, 10, 0.68, 0),
        C.Green, 15, FONT_BODY)

    -- Player 2 card (right)
    local p2Card = frame(f, "P2Card",
        UDim2.new(0.35, 0, 0.45, 0),
        UDim2.new(0.6, 0, 0.3, 0),
        C.BG2, 0)
    corner(p2Card, 16)
    stroke(p2Card, C.Red, 2)
    gradient(p2Card, C.BG2, Color3.fromRGB(50, 10, 10), 135)

    label(p2Card, "P2Name", data.Player2Name or "Player 2",
        UDim2.new(1, -20, 0, 44), UDim2.new(0, 10, 0.1, 0),
        C.White, 22, FONT_TITLE)
    label(p2Card, "P2Rank", "🏅 " .. tostring(p2Rank),
        UDim2.new(1, -20, 0, 28), UDim2.new(0, 10, 0.35, 0),
        C.Grey, 15, FONT_BODY)
    label(p2Card, "P2Level", "⭐ Level " .. tostring(p2Level),
        UDim2.new(1, -20, 0, 28), UDim2.new(0, 10, 0.52, 0),
        C.Grey, 15, FONT_BODY)
    label(p2Card, "P2Wins", "🏏 " .. tostring(p2Wins) .. " Wins",
        UDim2.new(1, -20, 0, 28), UDim2.new(0, 10, 0.68, 0),
        C.Green, 15, FONT_BODY)

    -- Queue type badge
    local badgeLbl = label(f, "QueueBadge", data.QueueType or "Casual",
        UDim2.new(0, 120, 0, 30), UDim2.new(0.5, -60, 0.88, 0),
        C.BG, 16, FONT_TITLE)
    badgeLbl.BackgroundColor3 = C.Gold
    badgeLbl.BackgroundTransparency = 0
    corner(badgeLbl, 8)

    -- Slide-in animation
    f.Position = UDim2.new(0, 0, 1, 0)
    TweenUtil.play(f, "Smooth", { Position = UDim2.new(0, 0, 0, 0) }, 0.5)

    return f
end

-- ─── Toss Screen ──────────────────────────────────────────────────────────────

local function buildTossScreen(matchId: string, p1Name: string)
    local root = ensureRoot()
    if _tossFrame then _tossFrame:Destroy() end

    local f = frame(root, "TossScreen", UDim2.new(1, 0, 1, 0),
        UDim2.new(0, 0, 0, 0), C.BG, 0, 20)
    _tossFrame = f
    gradient(f, Color3.fromRGB(6, 10, 26), Color3.fromRGB(18, 14, 38))

    local titleLbl = label(f, "TossTitle", "🪙  COIN TOSS",
        UDim2.new(1, 0, 0, 48), UDim2.new(0, 0, 0.05, 0),
        C.Gold, 32, Enum.Font.BuilderSansExtraBold)
    titleLbl.BackgroundTransparency = 1

    -- Coin Visual Disc (Generously spaced below title to prevent any overlap)
    local coinContainer = frame(f, "CoinContainer",
        UDim2.new(0, 130, 0, 130), UDim2.new(0.5, -65, 0.32, -65),
        Color3.fromRGB(255, 205, 0), 0)
    corner(coinContainer, 65)
    gradient(coinContainer, Color3.fromRGB(255, 235, 90), Color3.fromRGB(190, 130, 0), 45)
    stroke(coinContainer, Color3.fromRGB(255, 250, 180), 3.5)

    local coinInner = frame(coinContainer, "CoinInner",
        UDim2.new(1, -12, 1, -12), UDim2.new(0, 6, 0, 6),
        Color3.fromRGB(25, 18, 8), 0.2)
    corner(coinInner, 59)
    stroke(coinInner, Color3.fromRGB(255, 220, 50), 1.5)

    local coinEmoji = label(coinInner, "CoinEmoji", "👑",
        UDim2.new(1, 0, 0.6, 0), UDim2.new(0, 0, 0.08, 0),
        C.Gold, 46, Enum.Font.BuilderSansExtraBold)
    coinEmoji.BackgroundTransparency = 1

    local coinBadge = label(coinInner, "CoinBadge", "HEADS",
        UDim2.new(1, 0, 0.3, 0), UDim2.new(0, 0, 0.65, 0),
        C.Gold, 13, Enum.Font.BuilderSansBold)
    coinBadge.BackgroundTransparency = 1

    -- Animated coin spin (scale X pulses to simulate 3D flip)
    local spinConn: RBXScriptConnection? = nil
    local angle = 0
    spinConn = RunService.Heartbeat:Connect(function(dt)
        angle = angle + dt * 420
        local cosVal = math.cos(math.rad(angle))
        local scaleX = math.max(0.04, math.abs(cosVal))
        coinContainer.Size = UDim2.new(0, 130 * scaleX, 0, 130)
        coinContainer.Position = UDim2.new(0.5, -65 * scaleX, 0.32, -65)

        if cosVal >= 0 then
            coinEmoji.Text = "👑"
            coinBadge.Text = "HEADS"
        else
            coinEmoji.Text = "🪙"
            coinBadge.Text = "TAILS"
        end
    end)

    -- Store connection on coinContainer so showTossResult can disconnect cleanly
    coinContainer:SetAttribute("SpinActive", true)
    task.delay(GameConfig.CRICKET.TOSS_FLIP_DURATION + 3, function()
        if spinConn then spinConn:Disconnect() end
    end)

    -- If local player is P1, show Heads/Tails buttons
    local localIsP1 = (LocalPlayer.DisplayName == p1Name or LocalPlayer.Name == p1Name)
    if localIsP1 then
        local callPrompt = label(f, "CallPrompt", "You call the toss!",
            UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0.54, 0),
            C.White, 20, Enum.Font.BuilderSansBold)
        callPrompt.BackgroundTransparency = 1

        local headsBtn = button(f, "HeadsBtn", "👑 HEADS",
            UDim2.new(0, 165, 0, 52), UDim2.new(0.32, -82, 0.65, 0),
            C.Gold, C.BG, 18, Enum.Font.BuilderSansExtraBold)
        corner(headsBtn, 12)
        stroke(headsBtn, C.White, 2)

        local tailsBtn = button(f, "TailsBtn", "🪙 TAILS",
            UDim2.new(0, 165, 0, 52), UDim2.new(0.68, -82, 0.65, 0),
            Color3.fromRGB(30, 45, 80), C.White, 18, Enum.Font.BuilderSansExtraBold)
        corner(tailsBtn, 12)
        stroke(tailsBtn, Color3.fromRGB(100, 140, 220), 2)

        headsBtn.Activated:Connect(function()
            headsBtn.BackgroundColor3 = Color3.fromRGB(0, 220, 120)
            SignalBus:Fire("MatchHUD_TossCall", { MatchId = matchId, Call = Enums.TossCall.Heads })
        end)
        tailsBtn.Activated:Connect(function()
            tailsBtn.BackgroundColor3 = Color3.fromRGB(0, 220, 120)
            SignalBus:Fire("MatchHUD_TossCall", { MatchId = matchId, Call = Enums.TossCall.Tails })
        end)
    else
        label(f, "WaitPrompt", "Waiting for opponent to call the toss...",
            UDim2.new(1, 0, 0, 32), UDim2.new(0, 0, 0.58, 0),
            C.Grey, 18, FONT_BODY)
    end

    -- Fade in
    f.BackgroundTransparency = 1
    TweenUtil.play(f, "Fade", { BackgroundTransparency = 0 }, 0.5)

    return f
end

-- ─── Toss Result Overlay ──────────────────────────────────────────────────────

local function showTossResult(data: table)
    if not _tossFrame then return end

    -- Clear call buttons
    for _, child in ipairs(_tossFrame:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    local callPrompt = _tossFrame:FindFirstChild("CallPrompt")
    if callPrompt then callPrompt:Destroy() end
    local waitPrompt = _tossFrame:FindFirstChild("WaitPrompt")
    if waitPrompt then waitPrompt:Destroy() end

    -- Stop coin spin and lock to winning face
    local coinContainer = _tossFrame:FindFirstChild("CoinContainer")
    if coinContainer then
        coinContainer:SetAttribute("SpinActive", false)
        coinContainer.Size = UDim2.new(0, 130, 0, 130)
        coinContainer.Position = UDim2.new(0.5, -65, 0.32, -65)

        local isHeads = (data.CoinResult == Enums.TossCall.Heads or data.CoinResult == "Heads")
        local inner = coinContainer:FindFirstChild("CoinInner")
        if inner then
            local emojiLbl = inner:FindFirstChild("CoinEmoji") :: TextLabel?
            local badgeLbl = inner:FindFirstChild("CoinBadge") :: TextLabel?
            if emojiLbl then
                emojiLbl.BackgroundTransparency = 1
                emojiLbl.Text = isHeads and "👑" or "🪙"
                emojiLbl.Font = Enum.Font.BuilderSansExtraBold
                emojiLbl.RichText = true
            end
            if badgeLbl then
                badgeLbl.BackgroundTransparency = 1
                badgeLbl.Text = isHeads and "HEADS" or "TAILS"
                badgeLbl.Font = Enum.Font.BuilderSansBold
                badgeLbl.RichText = true
            end
        end

        -- Spring bounce on result
        TweenUtil.play(coinContainer, "Spring", {
            Size = UDim2.new(0, 144, 0, 144),
            Position = UDim2.new(0.5, -72, 0.32, -72),
        }, 0.3)
    end

    -- Winner announcement
    local resultLbl = label(_tossFrame, "ResultLabel",
        "🏆 " .. string.upper(data.WinnerName or "PLAYER") .. " WON THE TOSS!",
        UDim2.new(0.9, 0, 0, 44), UDim2.new(0.05, 0, 0.54, 0),
        C.Gold, 26, Enum.Font.BuilderSansExtraBold)
    resultLbl.BackgroundTransparency = 1

    local subLbl = label(_tossFrame, "ResultSub",
        ("Coin landed on %s"):format(data.CoinResult == Enums.TossCall.Heads and "👑 HEADS" or "🪙 TAILS"),
        UDim2.new(0.9, 0, 0, 28), UDim2.new(0.05, 0, 0.63, 0),
        C.White, 16, Enum.Font.BuilderSansBold)
    subLbl.BackgroundTransparency = 1

    TweenUtil.play(resultLbl, "Spring", { TextSize = 30 }, 0.3)
end

-- ─── Toss Choice Screen ───────────────────────────────────────────────────────

local function buildTossChoiceScreen(data: table, onChoice: (string) -> ())
    local root = ensureRoot()
    if _tossChoiceFrame then _tossChoiceFrame:Destroy() end

    local f = frame(root, "TossChoiceScreen",
        UDim2.new(0, 480, 0, 240), UDim2.new(0.5, -240, 0.5, -120),
        C.BG2, 0, 35)
    corner(f, 20)
    stroke(f, C.Gold, 2.5)
    _tossChoiceFrame = f

    label(f, "ChoiceTitle", "🏆 " .. (data.WinnerName or "Player") .. " won the toss!",
        UDim2.new(1, -20, 0, 36), UDim2.new(0, 10, 0, 16),
        C.Gold, 22, FONT_TITLE)

    label(f, "ChoiceSubtitle", "Select your match strategy to begin:",
        UDim2.new(1, -20, 0, 24), UDim2.new(0, 10, 0, 56),
        C.White, 14, FONT_BODY)

    local batBtn = button(f, "BatBtn", "🏏  BAT FIRST",
        UDim2.new(0, 200, 0, 54), UDim2.new(0, 24, 0, 110),
        Color3.fromRGB(25, 140, 65), C.White, 18)
    corner(batBtn, 12)
    stroke(batBtn, Color3.fromRGB(60, 230, 120), 2)

    local bowlBtn = button(f, "BowlBtn", "🎯  BOWL FIRST",
        UDim2.new(0, 200, 0, 54), UDim2.new(1, -224, 0, 110),
        Color3.fromRGB(30, 80, 180), C.White, 18)
    corner(bowlBtn, 12)
    stroke(bowlBtn, Color3.fromRGB(80, 160, 255), 2)

    batBtn.Activated:Connect(function()
        onChoice(Enums.BattingRole.Batter)
        f:Destroy()
    end)
    bowlBtn.Activated:Connect(function()
        onChoice(Enums.BattingRole.Bowler)
        f:Destroy()
    end)

    -- Slide in
    f.Size = UDim2.new(0, 100, 0, 50)
    f.Position = UDim2.new(0.5, -50, 0.5, -25)
    TweenUtil.play(f, "Spring", {
        Size = UDim2.new(0, 480, 0, 240),
        Position = UDim2.new(0.5, -240, 0.5, -120),
    }, 0.35)

    return f
end

-- ─── Quit Match Modal ─────────────────────────────────────────────────────────

local _quitModalOverlay: Frame? = nil

local function showQuitConfirmationModal()
    if _quitModalOverlay then return end
    local root = ensureRoot()

    local overlay = frame(root, "QuitModalOverlay",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        Color3.fromRGB(0, 0, 0), 0.6, 90)
    _quitModalOverlay = overlay

    local card = frame(overlay, "QuitModalCard",
        UDim2.new(0, 420, 0, 240), UDim2.new(0.5, -210, 0.5, -120),
        C.BG2, 0, 91)
    corner(card, 16)
    stroke(card, C.Red, 2)
    gradient(card, C.BG2, Color3.fromRGB(35, 12, 18), 90)

    label(card, "QuitTitle", "⚠️ QUIT MATCH?",
        UDim2.new(1, -20, 0, 38), UDim2.new(0, 10, 0, 16),
        C.Gold, 24, FONT_TITLE, 1, 92)

    label(card, "QuitDesc", "Leaving now will forfeit the match.\nYour opponent will win.",
        UDim2.new(1, -30, 0, 54), UDim2.new(0, 15, 0, 60),
        C.White, 15, FONT_BODY, 1, 92)

    local confirmBtn = button(card, "ConfirmQuitBtn", "QUIT MATCH",
        UDim2.new(0, 160, 0, 44), UDim2.new(0.08, 0, 0.68, 0),
        C.Red, C.White, 15)
    confirmBtn.ZIndex = 93

    local cancelBtn = button(card, "CancelQuitBtn", "CANCEL",
        UDim2.new(0, 160, 0, 44), UDim2.new(0.53, 0, 0.68, 0),
        Color3.fromRGB(60, 60, 80), C.White, 15)
    cancelBtn.ZIndex = 93

    -- Spring animation on appearance
    card.Size = UDim2.new(0, 360, 0, 200)
    card.Position = UDim2.new(0.5, -180, 0.5, -100)
    TweenUtil.play(card, "Spring", {
        Size = UDim2.new(0, 420, 0, 240),
        Position = UDim2.new(0.5, -210, 0.5, -120),
    }, 0.35)

    confirmBtn.Activated:Connect(function()
        if _quitModalOverlay then
            _quitModalOverlay:Destroy()
            _quitModalOverlay = nil
        end
        local Net = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))
        Net.fireServer(Enums.RemoteEvent.ForfeitMatchRequest, {
            MatchId = _currentMatchId,
        })
        SignalBus:Fire("ReturnLobbyRequested")
    end)

    cancelBtn.Activated:Connect(function()
        if _quitModalOverlay then
            TweenUtil.play(card, "Smooth", { Size = UDim2.new(0, 340, 0, 190), BackgroundTransparency = 1 }, 0.2)
            task.delay(0.22, function()
                if _quitModalOverlay then
                    _quitModalOverlay:Destroy()
                    _quitModalOverlay = nil
                end
            end)
        end
    end)
end

-- ─── Post-Quit Queue Prompt ──────────────────────────────────────────────────

local _postQuitOverlay: Frame? = nil

local function buildPostQuitPrompt(onJoinQueue: () -> (), onNotNow: () -> ())
    if _postQuitOverlay then _postQuitOverlay:Destroy() end
    local root = ensureRoot()

    local overlay = frame(root, "PostQuitModalOverlay",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        Color3.fromRGB(0, 0, 0), 0.55, 95)
    _postQuitOverlay = overlay

    local card = frame(overlay, "PostQuitCard",
        UDim2.new(0, 420, 0, 250), UDim2.new(0.5, -210, 0.5, -125),
        C.BG2, 0, 96)
    corner(card, 16)
    stroke(card, C.Gold, 2)
    gradient(card, C.BG2, Color3.fromRGB(15, 18, 32), 90)

    label(card, "PromptTitle", "MATCH ENDED",
        UDim2.new(1, -20, 0, 36), UDim2.new(0, 10, 0, 16),
        C.Gold, 24, FONT_TITLE, 1, 97)

    label(card, "PromptDesc", "You forfeited the match.\nWant to play another match?",
        UDim2.new(1, -30, 0, 54), UDim2.new(0, 15, 0, 60),
        C.White, 15, FONT_BODY, 1, 97)

    local joinBtn = button(card, "JoinQueueBtn", "🏏 JOIN QUEUE",
        UDim2.new(0, 165, 0, 44), UDim2.new(0.07, 0, 0.68, 0),
        C.Green, C.BG, 15)
    joinBtn.ZIndex = 98

    local notNowBtn = button(card, "NotNowBtn", "NOT NOW",
        UDim2.new(0, 165, 0, 44), UDim2.new(0.53, 0, 0.68, 0),
        Color3.fromRGB(60, 60, 80), C.White, 15)
    notNowBtn.ZIndex = 98

    -- Animate card
    card.Size = UDim2.new(0, 360, 0, 210)
    card.Position = UDim2.new(0.5, -180, 0.5, -105)
    TweenUtil.play(card, "Spring", {
        Size = UDim2.new(0, 420, 0, 250),
        Position = UDim2.new(0.5, -210, 0.5, -125),
    }, 0.35)

    joinBtn.Activated:Connect(function()
        if _postQuitOverlay then
            _postQuitOverlay:Destroy()
            _postQuitOverlay = nil
        end
        if onJoinQueue then onJoinQueue() end
    end)

    notNowBtn.Activated:Connect(function()
        if _postQuitOverlay then
            TweenUtil.play(card, "Smooth", { Size = UDim2.new(0, 340, 0, 200), BackgroundTransparency = 1 }, 0.2)
            task.delay(0.22, function()
                if _postQuitOverlay then
                    _postQuitOverlay:Destroy()
                    _postQuitOverlay = nil
                end
                if onNotNow then onNotNow() end
            end)
        end
    end)
end

-- Key listener for Escape key mid-match
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if input.KeyCode == Enum.KeyCode.Escape and _currentMatchId ~= "" then
        showQuitConfirmationModal()
    end
end)

-- ─── Scoreboard Bar ───────────────────────────────────────────────────────────

local function buildScoreboard()
    local root = ensureRoot()
    if _scorebarFrame then _scorebarFrame:Destroy() end

    local bar = frame(root, "ScoreBar",
        UDim2.new(1, 0, 0, 62), UDim2.new(0, 0, 0, 0),
        C.BG, 0, 5)
    gradient(bar, C.BG, Color3.fromRGB(10, 10, 25), 90)
    stroke(bar, C.Gold, 1)
    _scorebarFrame = bar

    -- Left: Batter info
    local batterPanel = frame(bar, "BatterPanel",
        UDim2.new(0.34, 0, 1, -4), UDim2.new(0.01, 0, 0, 2),
        C.BG2, 0.3)
    corner(batterPanel, 6)

    label(batterPanel, "BatterLabel", "BATTING",
        UDim2.new(0.4, 0, 0.45, 0), UDim2.new(0, 6, 0, 2),
        C.Green, 10, FONT_TITLE)
    label(batterPanel, "BatterName", "Batter",
        UDim2.new(0.55, 0, 0.55, 0), UDim2.new(0.38, 0, 0.04, 0),
        C.White, 15, FONT_TITLE)
    label(batterPanel, "BatterScore", "0",
        UDim2.new(0.25, 0, 0.7, 0), UDim2.new(0.74, 0, 0.1, 0),
        C.Gold, 28, FONT_NUM)
    label(batterPanel, "BatterWickets", "W: 0",
        UDim2.new(0.3, 0, 0.35, 0), UDim2.new(0.38, 0, 0.6, 0),
        C.Red, 11, FONT_BODY)

    -- Center: Match info
    local centerPanel = frame(bar, "CenterPanel",
        UDim2.new(0.20, 0, 1, -4), UDim2.new(0.36, 0, 0, 2),
        C.BG2, 0.2)
    corner(centerPanel, 6)

    label(centerPanel, "OversLabel", "0.0 / " .. tostring(GameConfig.CRICKET.OVERS_PER_INNINGS) .. ".0",
        UDim2.new(1, -6, 0.45, 0), UDim2.new(0, 3, 0.04, 0),
        C.Gold, 14, FONT_TITLE)
    label(centerPanel, "CRRLabel", "CRR: 0.0",
        UDim2.new(1, -6, 0.3, 0), UDim2.new(0, 3, 0.52, 0),
        C.Grey, 11, FONT_BODY)
    label(centerPanel, "TargetLabel", "",
        UDim2.new(1, -6, 0.25, 0), UDim2.new(0, 3, 0.75, 0),
        C.Gold, 11, FONT_BODY)

    -- Right: Bowler info
    local bowlerPanel = frame(bar, "BowlerPanel",
        UDim2.new(0.34, 0, 1, -4), UDim2.new(0.57, 0, 0, 2),
        C.BG2, 0.3)
    corner(bowlerPanel, 6)

    label(bowlerPanel, "BowlerLabel", "BOWLING",
        UDim2.new(0.4, 0, 0.45, 0), UDim2.new(0.6, 0, 0, 2),
        C.Red, 10, FONT_TITLE)
    label(bowlerPanel, "BowlerName", "Bowler",
        UDim2.new(0.55, 0, 0.55, 0), UDim2.new(0.05, 0, 0.04, 0),
        C.White, 15, FONT_TITLE)

    -- Far Right: Quit / Escape Button
    local quitBtn = button(bar, "MatchQuitBtn", "🚪 QUIT",
        UDim2.new(0.07, 0, 1, -8), UDim2.new(0.92, 0, 0, 4),
        C.Red, C.White, 12)
    quitBtn.ZIndex = 10
    quitBtn.Activated:Connect(function()
        showQuitConfirmationModal()
    end)

    return bar
end

-- ─── Ball Dots (Over Tracker) ─────────────────────────────────────────────────

local function buildBallDots()
    local root = ensureRoot()
    if _ballDots then _ballDots:Destroy() end

    local dotBar = frame(root, "BallDots",
        UDim2.new(0, 180, 0, 22), UDim2.new(0.5, -90, 0, 64),
        C.BG2, 0.3, 5)
    corner(dotBar, 6)
    _ballDots = dotBar

    for i = 1, 6 do
        local dot = frame(dotBar, "Dot" .. i,
            UDim2.new(0, 22, 0, 16),
            UDim2.new((i - 1) / 6 + 0.02, 0, 0.12, 0),
            C.Grey, 0)
        corner(dot, 4)
    end
    return dotBar
end

-- Update a single ball dot color
local function updateDot(ballIndex: number, isOut: boolean, runs: number)
    if not _ballDots then return end
    local dotIndex = ((ballIndex - 1) % 6) + 1
    local dot = _ballDots:FindFirstChild("Dot" .. dotIndex)
    if not dot then return end
    local targetColor = isOut and C.Red or (runs == 6 and C.Gold or C.Green)
    TweenUtil.play(dot, "Spring", { BackgroundColor3 = targetColor })
end

-- Reset dots for new over
local function resetDots()
    if not _ballDots then return end
    for i = 1, 6 do
        local dot = _ballDots:FindFirstChild("Dot" .. i)
        if dot then
            TweenUtil.play(dot, "Smooth", { BackgroundColor3 = C.Grey }, 0.3)
        end
    end
end

-- ─── Number Selection Panel ───────────────────────────────────────────────────

local _numberBtns: { [number]: TextButton } = {}
local _timerRing: Frame?
local _timerLabel: TextLabel?
local _confirmLabel: TextLabel?

local function buildNumberPanel(matchId: string, onSelect: (number) -> ())
    local root = ensureRoot()
    _revealToken = _revealToken + 1
    if _numberPanel then _numberPanel:Destroy() end
    _numberLocked   = false
    _selectedNumber = 0

    local isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
    local pWidth  = isTouch and 230 or 250
    local pHeight = isTouch and 175 or 195
    local posX    = isTouch and 242 or 262
    local posY    = -math.floor(pHeight / 2)

    -- Placed cleanly on the Right-Middle of the screen
    local panel = frame(root, "NumberPanel",
        UDim2.new(0, pWidth, 0, pHeight),
        UDim2.new(1, -posX, 0.5, posY),
        C.BG2, 0.15, 15)
    corner(panel, 14)
    stroke(panel, C.Gold, 1.5)
    gradient(panel, C.BG, Color3.fromRGB(12, 14, 28))
    _numberPanel = panel

    -- Instruction label on top-left
    label(panel, "Instruction", "SELECT NUMBER",
        UDim2.new(1, -44, 0, 20), UDim2.new(0, 10, 0, 6),
        C.Gold, isTouch and 11 or 12, FONT_TITLE, Enum.TextXAlignment.Left)

    -- Compact Circular Timer in Header
    local timerSize = isTouch and 26 or 28
    local timerBack = frame(panel, "TimerBack",
        UDim2.new(0, timerSize, 0, timerSize),
        UDim2.new(1, - (timerSize + 8), 0, 4),
        Color3.fromRGB(15, 15, 35), 0)
    corner(timerBack, math.floor(timerSize / 2))
    stroke(timerBack, C.Gold, 1.5)
    _timerRing = timerBack

    _timerLabel = label(timerBack, "TimerText", "10",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        C.Gold, isTouch and 12 or 14, FONT_NUM)

    -- 6 number buttons in a 3x2 grid
    local btnW = isTouch and 64 or 70
    local btnH = isTouch and 46 or 52
    local btnGapX = isTouch and 6 or 8
    local btnGapY = isTouch and 6 or 8
    local startX = isTouch and 10 or 11
    local startY = isTouch and 34 or 38
    local btnSize = UDim2.new(0, btnW, 0, btnH)

    local positions = {
        UDim2.new(0, startX, 0, startY),
        UDim2.new(0, startX + btnW + btnGapX, 0, startY),
        UDim2.new(0, startX + (btnW + btnGapX) * 2, 0, startY),
        UDim2.new(0, startX, 0, startY + btnH + btnGapY),
        UDim2.new(0, startX + btnW + btnGapX, 0, startY + btnH + btnGapY),
        UDim2.new(0, startX + (btnW + btnGapX) * 2, 0, startY + btnH + btnGapY),
    }

    _numberBtns = {}
    for i = 1, 6 do
        local numBtn = Instance.new("TextButton")
        numBtn.Name             = "NumBtn" .. i
        numBtn.Size             = btnSize
        numBtn.Position         = positions[i]
        numBtn.Text             = tostring(i)
        numBtn.TextColor3       = C.White
        numBtn.TextSize         = isTouch and 20 or 24
        numBtn.Font             = FONT_NUM
        numBtn.BackgroundColor3 = Color3.fromRGB(22, 28, 52)
        numBtn.BorderSizePixel  = 0
        numBtn.AutoButtonColor  = false
        numBtn.Parent           = panel
        corner(numBtn, 8)
        stroke(numBtn, Color3.fromRGB(55, 65, 105), 1.2)

        -- Hover / click animations
        numBtn.MouseEnter:Connect(function()
            if _numberLocked then return end
            TweenUtil.play(numBtn, "Spring", {
                BackgroundColor3 = Color3.fromRGB(40, 50, 95),
                Size = UDim2.new(0, btnW + 2, 0, btnH + 2),
            })
        end)
        numBtn.MouseLeave:Connect(function()
            if _numberLocked then return end
            if _selectedNumber == i then return end
            TweenUtil.play(numBtn, "Spring", {
                BackgroundColor3 = Color3.fromRGB(22, 28, 52),
                Size = btnSize,
            })
        end)
        numBtn.Activated:Connect(function()
            if _numberLocked then return end
            _selectedNumber = i

            -- Visual feedback: highlight selected, dim others
            for j, btn in pairs(_numberBtns) do
                if j == i then
                    TweenUtil.play(btn, "Spring", {
                        BackgroundColor3 = C.Gold,
                        Size = btnSize,
                    })
                    btn.TextColor3 = C.BG
                else
                    TweenUtil.play(btn, "Smooth", {
                        BackgroundColor3 = Color3.fromRGB(12, 12, 30),
                        Size = btnSize,
                    })
                    btn.TextColor3 = C.Grey
                end
            end

            -- Show confirm label
            if _confirmLabel then
                _confirmLabel.Text = "Selected: " .. i .. " • LOCKED IN ✓"
                _confirmLabel.TextColor3 = C.Green
                TweenUtil.play(_confirmLabel, "Spring", { TextSize = isTouch and 11 or 12 }, 0.2)
            end

            _numberLocked = true
            onSelect(i)
        end)

        _numberBtns[i] = numBtn
    end

    -- Confirmation label
    _confirmLabel = label(panel, "ConfirmLabel", "Tap to choose your shot...",
        UDim2.new(1, -16, 0, 16), UDim2.new(0, 8, 1, -22),
        C.Grey, isTouch and 10 or 11, FONT_BODY, Enum.TextXAlignment.Center)

    -- Slide in from right edge
    panel.Position = UDim2.new(1.15, 0, 0.5, posY)
    TweenUtil.play(panel, "Spring", { Position = UDim2.new(1, -posX, 0.5, posY) }, 0.45)

    return panel
end

-- ─── Number Panel: Waiting State (opponent chose, we're locked) ───────────────

local function showWaitingForOpponent()
    if not _numberPanel then return end
    -- Dim all buttons to show we're waiting
    for _, btn in pairs(_numberBtns) do
        TweenUtil.play(btn, "Smooth", {
            BackgroundTransparency = 0.6,
        }, 0.3)
    end
    if _confirmLabel then
        _confirmLabel.Text = "Waiting for opponent..."
        _confirmLabel.TextColor3 = C.Grey
    end
end

-- ─── Flank Duel Reveal State ────────────────────────────────────────────────
local _leftRevealCard:  Frame? = nil
local _rightRevealCard: Frame? = nil
local _clashBanner:     Frame? = nil

-- ─── Number Panel: Reveal Both Numbers (Left = Player, Right = Opponent) ────

local function showReveal(batterNum: number, bowlerNum: number, isOut: boolean, batterName: string?, bowlerName: string?, runs: number?)
    local root = ensureRoot()
    if not root then return end

    _revealToken = _revealToken + 1
    local currentToken = _revealToken

    -- Clean up previous reveal elements if still animating
    if _leftRevealCard and _leftRevealCard.Parent then _leftRevealCard:Destroy() end
    if _rightRevealCard and _rightRevealCard.Parent then _rightRevealCard:Destroy() end
    if _clashBanner and _clashBanner.Parent then _clashBanner:Destroy() end

    -- Hide bottom selection buttons during reveal so player focuses on Left vs Right action
    if _numberPanel then
        for _, btn in pairs(_numberBtns) do
            TweenUtil.play(btn, "Smooth", { BackgroundTransparency = 0.8 }, 0.2)
        end
        if _confirmLabel then
            _confirmLabel.Text = ""
        end
        TweenUtil.play(_numberPanel, "Smooth", { Position = UDim2.new(1.15, 0, 0.5, -90) }, 0.3)
    end

    local myName = LocalPlayer.Name
    local myDisplayName = LocalPlayer.DisplayName
    local isBatter = false

    if batterName and (batterName == myName or batterName == myDisplayName) then
        isBatter = true
    elseif bowlerName and (bowlerName == myName or bowlerName == myDisplayName) then
        isBatter = false
    elseif _localRole == Enums.BattingRole.Batter or _localRole == "Batter" then
        isBatter = true
    else
        isBatter = false
    end

    local myNum    = isBatter and batterNum or bowlerNum
    local oppNum   = isBatter and bowlerNum or batterNum
    local myRole   = isBatter and "BATTER 🏏" or "BOWLER 🎯"
    local oppRole  = isBatter and "BOWLER 🎯" or "BATTER 🏏"
    local oppName  = (isBatter and bowlerName or batterName) or "OPPONENT"

    -- ── LEFT FLANK CARD: PLAYER'S SELECTION (ALWAYS YOU) ──────────────────────
    local leftCard = frame(root, "LeftRevealCard",
        UDim2.new(0, 165, 0, 180),
        UDim2.new(-0.25, 0, 0.45, -90),
        Color3.fromRGB(10, 24, 48), 0.1, 45)
    corner(leftCard, 16)
    local lStroke = stroke(leftCard, isBatter and Color3.fromRGB(0, 230, 255) or Color3.fromRGB(255, 190, 40), 2.5)
    _leftRevealCard = leftCard

    local lHeader = frame(leftCard, "LHeader",
        UDim2.new(1, -16, 0, 30), UDim2.new(0, 8, 0, 8),
        Color3.fromRGB(16, 38, 75), 0)
    corner(lHeader, 8)
    label(lHeader, "LTxt", "YOU • " .. myRole,
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        Color3.fromRGB(0, 240, 255), 11, FONT_TITLE)

    local lDisc = frame(leftCard, "LDisc",
        UDim2.new(0, 86, 0, 86), UDim2.new(0.5, -43, 0, 44),
        isOut and (isBatter and Color3.fromRGB(180, 40, 40) or Color3.fromRGB(0, 170, 90))
              or (isBatter and Color3.fromRGB(0, 170, 90) or Color3.fromRGB(30, 110, 220)), 0)
    corner(lDisc, 43)
    stroke(lDisc, WHITE, 2)
    label(lDisc, "LNum", tostring(myNum),
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        WHITE, 52, FONT_NUM)

    label(leftCard, "LSub", "YOUR CHOICE",
        UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 1, -26),
        Color3.fromRGB(180, 215, 255), 11, FONT_BODY)

    -- ── RIGHT FLANK CARD: OPPONENT / BOT'S SELECTION ──────────────────────────
    local rightCard = frame(root, "RightRevealCard",
        UDim2.new(0, 165, 0, 180),
        UDim2.new(1.25, 0, 0.45, -90),
        Color3.fromRGB(48, 14, 28), 0.1, 45)
    corner(rightCard, 16)
    local rStroke = stroke(rightCard, isBatter and Color3.fromRGB(255, 60, 100) or Color3.fromRGB(0, 230, 255), 2.5)
    _rightRevealCard = rightCard

    local rHeader = frame(rightCard, "RHeader",
        UDim2.new(1, -16, 0, 30), UDim2.new(0, 8, 0, 8),
        Color3.fromRGB(70, 20, 38), 0)
    corner(rHeader, 8)
    label(rHeader, "RTxt", oppName .. " • " .. oppRole,
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        Color3.fromRGB(255, 140, 170), 11, FONT_TITLE)

    local rDisc = frame(rightCard, "RDisc",
        UDim2.new(0, 86, 0, 86), UDim2.new(0.5, -43, 0, 44),
        isOut and (isBatter and Color3.fromRGB(0, 170, 90) or Color3.fromRGB(180, 40, 40))
              or (isBatter and Color3.fromRGB(75, 75, 185) or Color3.fromRGB(0, 170, 90)), 0)
    corner(rDisc, 43)
    stroke(rDisc, WHITE, 2)
    label(rDisc, "RNum", tostring(oppNum),
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        WHITE, 52, FONT_NUM)

    label(rightCard, "RSub", "OPPONENT CHOICE",
        UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 1, -26),
        Color3.fromRGB(255, 190, 215), 11, FONT_BODY)

    -- ── CENTER CLASH SHOWDOWN BANNER ──────────────────────────────────────────
    local scoreEarned = runs or (not isOut and batterNum or 0)
    local mainText = isOut and "⚡ WICKET! OUT! ⚡" or (scoreEarned == 6 and "🚀 MAXIMUM! +6 RUNS" or (scoreEarned == 4 and "⚡ FOUR! BOUNDARY!" or ("🏏 +" .. scoreEarned .. " RUNS!")))
    local subText = isOut and ("MATCHED: " .. batterNum .. " = " .. bowlerNum) or ("Batter: " .. batterNum .. "  |  Bowler: " .. bowlerNum)

    local clash = frame(root, "ClashBanner",
        UDim2.new(0, 320, 0, 88),
        UDim2.new(0.5, -160, 0.45, -44),
        isOut and Color3.fromRGB(180, 20, 25) or Color3.fromRGB(12, 115, 48), 0.08, 48)
    corner(clash, 18)
    stroke(clash, isOut and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(60, 255, 140), 2.5)
    _clashBanner = clash

    label(clash, "ClashTitle", mainText,
        UDim2.new(1, 0, 0, 44), UDim2.new(0, 0, 0, 6),
        WHITE, 22, FONT_NUM)
    label(clash, "ClashSub", subText,
        UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 50),
        isOut and Color3.fromRGB(255, 210, 210) or Color3.fromRGB(210, 255, 220), 13, FONT_BODY)

    -- Slide Left & Right cards in with spring physics
    TweenUtil.play(leftCard, "Spring", { Position = UDim2.new(0, 36, 0.45, -90) }, 0.4)
    TweenUtil.play(rightCard, "Spring", { Position = UDim2.new(1, -201, 0.45, -90) }, 0.4)

    -- Pop clash banner
    clash.Size = UDim2.new(0, 260, 0, 68)
    clash.Position = UDim2.new(0.5, -130, 0.45, -34)
    TweenUtil.play(clash, "Spring", {
        Size = UDim2.new(0, 320, 0, 88),
        Position = UDim2.new(0.5, -160, 0.45, -44),
    }, 0.35)

    -- Auto dismiss after 2.4 seconds
    task.delay(2.4, function()
        if _revealToken ~= currentToken then return end
        if leftCard and leftCard.Parent then
            TweenUtil.play(leftCard, "Smooth", { Position = UDim2.new(-0.25, 0, 0.45, -90) }, 0.35)
        end
        if rightCard and rightCard.Parent then
            TweenUtil.play(rightCard, "Smooth", { Position = UDim2.new(1.25, 0, 0.45, -90) }, 0.35)
        end
        if clash and clash.Parent then
            TweenUtil.play(clash, "Smooth", { BackgroundTransparency = 1 }, 0.3)
        end

        task.delay(0.4, function()
            if _revealToken ~= currentToken then return end
            if leftCard and leftCard.Parent then leftCard:Destroy() end
            if rightCard and rightCard.Parent then rightCard:Destroy() end
            if clash and clash.Parent then clash:Destroy() end
            if _numberPanel then _numberPanel:Destroy(); _numberPanel = nil end
        end)
    end)
end

-- ─── Scoreboard Update ────────────────────────────────────────────────────────

local function updateScoreboard(state: table)
    if not _scorebarFrame then return end

    local batterPanel  = _scorebarFrame:FindFirstChild("BatterPanel")
    local centerPanel  = _scorebarFrame:FindFirstChild("CenterPanel")
    local bowlerPanel  = _scorebarFrame:FindFirstChild("BowlerPanel")

    if batterPanel then
        local nameLbl  = batterPanel:FindFirstChild("BatterName")  :: TextLabel?
        local scoreLbl = batterPanel:FindFirstChild("BatterScore") :: TextLabel?
        local wLbl     = batterPanel:FindFirstChild("BatterWickets"):: TextLabel?

        if nameLbl  then nameLbl.Text  = state.BatterName or "Batter" end
        if wLbl     then wLbl.Text     = "W: " .. (state.BatterWickets or 0) end

        -- Animate score change
        if scoreLbl then
            local prevScore = tonumber(scoreLbl.Text) or 0
            local newScore  = state.BatterScore or 0
            if newScore ~= prevScore then
                scoreLbl.Text = tostring(newScore)
                -- Brief gold flash
                TweenUtil.play(scoreLbl, "Spring", { TextColor3 = C.Gold })
                task.delay(0.4, function()
                    TweenUtil.play(scoreLbl, "Smooth", { TextColor3 = C.Gold }, 0.3)
                end)
            end
        end
    end

    if centerPanel then
        local oversLbl  = centerPanel:FindFirstChild("OversLabel")  :: TextLabel?
        local crrLbl    = centerPanel:FindFirstChild("CRRLabel")    :: TextLabel?
        local targetLbl = centerPanel:FindFirstChild("TargetLabel") :: TextLabel?

        if oversLbl  then oversLbl.Text  = (state.Overs or "0.0") .. " / " .. (state.TotalOvers or "6.0") end
        if crrLbl    then crrLbl.Text    = "CRR: " .. tostring(state.CurrentRunRate or 0) end
        if targetLbl then
            if state.Target then
                targetLbl.Text       = "Need: " .. (state.Required or "?") .. " off " .. (state.RequiredBalls or "?")
                targetLbl.TextColor3 = (state.Required or 999) <= 12 and C.Red or C.Gold
            else
                targetLbl.Text = ""
            end
        end
    end

    if bowlerPanel then
        local nameLbl = bowlerPanel:FindFirstChild("BowlerName") :: TextLabel?
        if nameLbl then nameLbl.Text = state.BowlerName or "Bowler" end
    end
end

-- ─── Commentary Ticker ────────────────────────────────────────────────────────

local function buildCommentaryTicker()
    local root = ensureRoot()

    local tickerBg = frame(root, "CommentaryBar",
        UDim2.new(1, 0, 0, 32), UDim2.new(0, 0, 1, -32),
        C.BG2, 0.2, 4)
    stroke(tickerBg, C.Gold, 1)

    local lbl = label(tickerBg, "CommentaryText", "Welcome to Hand Cricket Arena!",
        UDim2.new(1, -20, 1, 0), UDim2.new(0, 10, 0, 0),
        C.White, 14, FONT_BODY)
    lbl.TextXAlignment = Enum.TextXAlignment.Left

    _commentaryLabel = lbl
    return lbl
end

-- ─── Innings Break Screen ─────────────────────────────────────────────────────

local function buildInningsBreakScreen(data: table)
    local root = ensureRoot()
    if _inningsFrame then _inningsFrame:Destroy() end

    local f = frame(root, "InningsBreak",
        UDim2.new(0.7, 0, 0.45, 0), UDim2.new(0.15, 0, 0.28, 0),
        C.BG2, 0, 30)
    corner(f, 20)
    stroke(f, C.Gold, 2)
    gradient(f, C.BG, Color3.fromRGB(15, 10, 30))
    _inningsFrame = f

    label(f, "Title", "⚡ INNINGS BREAK",
        UDim2.new(1, 0, 0, 44), UDim2.new(0, 0, 0.04, 0),
        C.Gold, 26, FONT_TITLE)
    label(f, "Score1st", "1st Innings: " .. (data.FirstInningsScore or 0),
        UDim2.new(1, -20, 0, 36), UDim2.new(0, 10, 0.26, 0),
        C.White, 20, FONT_TITLE)
    label(f, "Target", "Target: " .. ((data.Target or 0)),
        UDim2.new(1, -20, 0, 36), UDim2.new(0, 10, 0.49, 0),
        C.Gold, 24, FONT_TITLE)
    label(f, "Chaser", data.FirstBatterName .. " set the target",
        UDim2.new(1, -20, 0, 28), UDim2.new(0, 10, 0.71, 0),
        C.Grey, 15, FONT_BODY)

    -- Slide in
    f.Position = UDim2.new(0.15, 0, -0.5, 0)
    TweenUtil.play(f, "Spring", { Position = UDim2.new(0.15, 0, 0.28, 0) })

    -- Auto-dismiss after break duration
    task.delay((data.Duration or 5) - 0.5, function()
        if f and f.Parent then
            TweenUtil.play(f, "Smooth", { Position = UDim2.new(0.15, 0, 1.1, 0) }, 0.5)
            task.delay(0.6, function()
                if f and f.Parent then f:Destroy() end
                _inningsFrame = nil
            end)
        end
    end)

    return f
end

-- ─── Winner / Results Screen ──────────────────────────────────────────────────

local function buildResultScreen(data: table,
    onPlayAgain: () -> (),
    onLobby:     () -> ()
)
    local root = ensureRoot()
    if _resultFrame then _resultFrame:Destroy() end

    local f = frame(root, "ResultScreen",
        UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0),
        C.BG, 0, 50)
    gradient(f,
        data.IsWinner and Color3.fromRGB(5, 20, 5)  or Color3.fromRGB(20, 5, 5),
        C.BG)
    _resultFrame = f

    -- Winner / Loser heading
    local heading
    local headingColor
    if data.Forfeit then
        if data.IsWinner then
            heading = "🏆 OPPONENT FORFEITED!"
            headingColor = C.Green
        else
            heading = "MATCH FORFEITED"
            headingColor = C.Red
        end
    elseif data.IsDraw then
        heading = "⚖️ MATCH TIED!"
        headingColor = C.Gold
    elseif data.IsWinner then
        heading = "🏆 VICTORY!"
        headingColor = C.Green
    else
        heading = "😞 DEFEAT"
        headingColor = C.Red
    end

    label(f, "Heading", heading,
        UDim2.new(1, 0, 0, 70), UDim2.new(0, 0, 0.08, 0),
        headingColor, 44, FONT_NUM)

    -- Winner name / forfeit description
    local subText = data.WinnerName
    if data.Forfeit then
        if data.IsWinner then
            subText = (data.QuitterName or "Opponent") .. " left the match. You Win!"
        else
            subText = "You left the match."
        end
    end

    label(f, "WinnerName", subText,
        UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0.22, 0),
        C.White, 22, FONT_TITLE)

    -- Stats card
    local statsCard = frame(f, "StatsCard",
        UDim2.new(0.55, 0, 0.38, 0), UDim2.new(0.225, 0, 0.34, 0),
        C.BG2, 0)
    corner(statsCard, 16)
    stroke(statsCard, headingColor, 1.5)

    -- Stat rows
    local statDefs = {
        { "Your Score",    tostring(data.YourScore or 0) },
        { "Opp Score",     tostring(data.OpponentScore or 0) },
        { "Wickets",       tostring(data.Wickets or 0) },
        { "Balls Played",  tostring(data.BallsPlayed or 0) },
        { "Strike Rate",   (data.StrikeRate or 0) .. "%" },
        { "Run Rate",      tostring(data.RunRate or 0) },
        { "Match Time",    (data.Duration or 0) .. "s" },
    }

    for i, stat in ipairs(statDefs) do
        local rowY = (i - 1) / #statDefs
        label(statsCard, "StatKey" .. i, stat[1],
            UDim2.new(0.5, -10, 1 / #statDefs - 0.01, 0),
            UDim2.new(0.02, 0, rowY + 0.02, 0),
            C.Grey, 14, FONT_BODY)
        label(statsCard, "StatVal" .. i, stat[2],
            UDim2.new(0.48, -10, 1 / #statDefs - 0.01, 0),
            UDim2.new(0.52, 0, rowY + 0.02, 0),
            C.White, 15, FONT_TITLE)
    end

    -- Buttons (appear smoothly after 1.2s so player can review stats then choose action)
    local btnArea = frame(f, "BtnArea",
        UDim2.new(0.6, 0, 0, 56), UDim2.new(0.2, 0, 0.79, 0),
        C.BG, 1)

    task.delay(1.2, function()
        if not f or not f.Parent then return end

        local playAgainText = data.IsPractice and "⚡ PLAY AGAIN (VS BOT)" or "🏆 PLAY AGAIN (RANKED)"
        local playAgainBtn = button(btnArea, "PlayAgainBtn", playAgainText,
            UDim2.new(0.46, 0, 1, 0), UDim2.new(0.02, 0, 0, 0),
            data.IsPractice and Color3.fromRGB(0, 190, 80) or Color3.fromRGB(0, 160, 255), C.White, 16)
        corner(playAgainBtn, 12)

        local lobbyBtn = button(btnArea, "LobbyBtn", "🏠 RETURN TO LOBBY",
            UDim2.new(0.46, 0, 1, 0), UDim2.new(0.52, 0, 0, 0),
            Color3.fromRGB(45, 55, 75), C.White, 16)
        corner(lobbyBtn, 12)

        playAgainBtn.Activated:Connect(onPlayAgain)
        lobbyBtn.Activated:Connect(onLobby)

        -- Animate in buttons
        btnArea.BackgroundTransparency = 1
        TweenUtil.play(btnArea, "Spring", { Position = UDim2.new(0.2, 0, 0.77, 0) }, 0.4)
    end)

    -- Slide up
    f.Position = UDim2.new(0, 0, 1, 0)
    TweenUtil.play(f, "Smooth", { Position = UDim2.new(0, 0, 0, 0) }, 0.6)

    return f
end

-- ─── Score Animation (score flash on run) ─────────────────────────────────────

local function animateScoreFlash(runs: number, isOut: boolean)
    if not _scorebarFrame then return end
    local batterPanel = _scorebarFrame:FindFirstChild("BatterPanel")
    if not batterPanel then return end
    local scoreLbl = batterPanel:FindFirstChild("BatterScore") :: TextLabel?
    if not scoreLbl then return end

    if isOut then
        -- Red flash + bounce
        TweenUtil.play(scoreLbl, "Spring", { TextColor3 = C.Red }, 0.15)
        task.delay(0.4, function()
            TweenUtil.play(scoreLbl, "Smooth", { TextColor3 = C.Gold }, 0.3)
        end)
    elseif runs == 6 then
        -- Gold burst + scale pop
        TweenUtil.play(scoreLbl, "Elastic", { TextSize = 38 }, 0.2)
        task.delay(0.4, function()
            TweenUtil.play(scoreLbl, "Smooth", { TextSize = 28 }, 0.3)
        end)
    else
        -- Regular green flash
        TweenUtil.play(scoreLbl, "Spring", { TextColor3 = C.Green }, 0.15)
        task.delay(0.3, function()
            TweenUtil.play(scoreLbl, "Smooth", { TextColor3 = C.Gold }, 0.3)
        end)
    end
end

-- ─── Cleanup ──────────────────────────────────────────────────────────────────

local function dismissGameplayHUD()
    local frames = { _scorebarFrame, _ballDots, _numberPanel, _inningsFrame,
                     _tossFrame, _tossChoiceFrame, _introFrame, _quitModalOverlay }
    for _, f in ipairs(frames) do
        if f and f.Parent then
            f:Destroy()
        end
    end
    _scorebarFrame = nil; _ballDots = nil; _numberPanel = nil
    _inningsFrame = nil; _tossFrame = nil; _tossChoiceFrame = nil
    _introFrame = nil; _quitModalOverlay = nil
    _numberLocked = false; _selectedNumber = 0
end

local function teardownAll()
    dismissGameplayHUD()
    if _resultFrame and _resultFrame.Parent then
        _resultFrame:Destroy()
    end
    _resultFrame = nil
    if _postQuitOverlay and _postQuitOverlay.Parent then
        _postQuitOverlay:Destroy()
    end
    _postQuitOverlay = nil
    _commentaryLabel = nil
    _currentMatchId = ""
    if _root then
        _root:ClearAllChildren()
        _root.Enabled = false
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────
local MatchHUDController = {}

function MatchHUDController.init()
    -- Pre-create root GUI
    ensureRoot()
    print("[MatchHUDController] Initialised.")
end

function MatchHUDController.setMatchId(matchId: string)
    _currentMatchId = matchId or ""
end

function MatchHUDController.showIntro(data: table)
    if data and data.MatchId then
        _currentMatchId = data.MatchId
    end
    buildIntroScreen(data)
end

function MatchHUDController.showToss(matchId: string, p1Name: string)
    if matchId and matchId ~= "" then
        _currentMatchId = matchId
    end
    buildTossScreen(matchId, p1Name)
end

function MatchHUDController.showTossResult(data: table)
    if data and data.MatchId then
        _currentMatchId = data.MatchId
    end
    showTossResult(data)
end

function MatchHUDController.showTossChoice(data: table, onChoice: (string) -> ())
    if data and data.MatchId then
        _currentMatchId = data.MatchId
    end
    buildTossChoiceScreen(data, onChoice)
end

function MatchHUDController.dismissIntroAndToss()
    local frames = { _introFrame, _tossFrame }
    for _, f in ipairs(frames) do
        if f and f.Parent then
            TweenUtil.play(f, "Smooth", { BackgroundTransparency = 1 }, 0.4)
            task.delay(0.5, function()
                if f and f.Parent then f:Destroy() end
            end)
        end
    end
    _introFrame = nil; _tossFrame = nil

    -- Build the persistent HUD elements
    buildScoreboard()
    buildBallDots()
    local ticker = buildCommentaryTicker()

    -- Give CommentarySystem its label reference
    local commSys = _G.__CommentarySystem
    if commSys then commSys.setLabel(ticker) end
end

--- Called when gameplay begins (Phase=FirstInnings) to clear any
--- toss / choice frames still on screen after roles are assigned.
function MatchHUDController.dismissTossScreens()
    local frames = { _tossFrame, _tossChoiceFrame }
    for _, f in ipairs(frames) do
        if f and f.Parent then
            TweenUtil.play(f, "Smooth", { BackgroundTransparency = 1 }, 0.35)
            task.delay(0.4, function()
                if f and f.Parent then f:Destroy() end
            end)
        end
    end
    _tossFrame = nil
    _tossChoiceFrame = nil
end

function MatchHUDController.showNumberPanel(matchId: string, onSelect: (number) -> ())
    if matchId and matchId ~= "" then
        _currentMatchId = matchId
    end
    buildNumberPanel(matchId, onSelect)
end

function MatchHUDController.setNumberPanelWaiting()
    showWaitingForOpponent()
end

function MatchHUDController.setLocalRole(role: string)
    _localRole = role
end

function MatchHUDController.showNumberReveal(batterNum: number, bowlerNum: number, isOut: boolean, batterName: string?, bowlerName: string?, runs: number?)
    showReveal(batterNum, bowlerNum, isOut, batterName, bowlerName, runs)
end

function MatchHUDController.updateScoreboard(state: table)
    if state and state.MatchId and state.MatchId ~= "" then
        _currentMatchId = state.MatchId
    end
    updateScoreboard(state)
end

function MatchHUDController.animateScore(runs: number, isOut: boolean)
    animateScoreFlash(runs, isOut)
end

function MatchHUDController.updateBallDot(ballIndex: number, isOut: boolean, runs: number)
    updateDot(ballIndex, isOut, runs)
    if ballIndex % 6 == 0 then
        task.delay(0.8, resetDots)
    end
end

function MatchHUDController.updateCountdown(seconds: number)
    if _timerLabel then
        _timerLabel.Text = tostring(seconds)
        -- Color changes as time runs low
        local color = seconds > 5 and C.Gold or (seconds > 2 and Color3.fromRGB(255, 150, 0) or C.Red)
        _timerLabel.TextColor3 = color
        -- Pulse on final 3 seconds
        if seconds <= 3 then
            TweenUtil.play(_timerLabel, "Spring", { TextSize = 34 }, 0.1)
            task.delay(0.15, function()
                TweenUtil.play(_timerLabel, "Spring", { TextSize = 28 }, 0.1)
            end)
        end
    end
    if _timerRing then
        local pct   = math.clamp(seconds / GameConfig.CRICKET.BALL_TIMER_SECONDS, 0, 1)
        local color = seconds > 5 and C.Gold or C.Red
        -- Update ring stroke color as urgency increases
        local strokeObj = _timerRing:FindFirstChildOfClass("UIStroke")
        if strokeObj then strokeObj.Color = color end
    end
end

function MatchHUDController.showInningsBreak(data: table)
    buildInningsBreakScreen(data)
end

function MatchHUDController.showResult(data: table, onPlayAgain: () -> (), onLobby: () -> ())
    buildResultScreen(data, onPlayAgain, onLobby)
end

function MatchHUDController.getCommentaryLabel(): TextLabel?
    return _commentaryLabel
end

function MatchHUDController.showPostQuitPrompt(onJoinQueue: () -> (), onNotNow: () -> ())
    buildPostQuitPrompt(onJoinQueue, onNotNow)
end

function MatchHUDController.setLocalRole(role: string)
    _localRole = role
end

function MatchHUDController.dismissGameplayHUD()
    dismissGameplayHUD()
end

function MatchHUDController.teardown()
    teardownAll()
end

return MatchHUDController
