--[[
    CommentarySystem.client.lua
    ══════════════════════════════════════════════════════════════════
    Phase 3: Animated match commentary ticker.

    WHY THIS MODULE EXISTS:
      Provides immersive, dynamic commentary text during match play.
      Lines are selected from GameConfig.COMMENTARY pools based on
      game events, then displayed in the MatchHUD's commentary label
      with a typewriter animation.

    HOW IT CONNECTS:
      SignalBus "CommentaryFire" → CommentarySystem.show(type, customText?)
      MatchController fires SignalBus:Fire(Enums.Signal.CommentaryFire, type)
      on BallResult, Wicket, and special moment events.

    ANIMATION:
      Each line types out character-by-character (typewriter effect)
      then fades after a configurable display duration.

    Location in Studio: StarterPlayer > StarterPlayerScripts > Systems > CommentarySystem
    Type: ModuleScript (required by MatchController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local LocalPlayer = Players.LocalPlayer

local CommentarySystem = {}

-- ─── State ────────────────────────────────────────────────────────────────────
local _label: TextLabel? = nil
local _isTyping  = false
local _displayTime = 3.5  -- seconds to show each line

-- ─── Helpers ──────────────────────────────────────────────────────────────────
local function randomFrom(pool: {string}): string
    if not pool or #pool == 0 then return "" end
    return pool[math.random(1, #pool)]
end

-- Pick a line from the appropriate GameConfig.COMMENTARY pool
local function pickLine(commentaryType: string, customText: string?): string
    if customText and customText ~= "" then return customText end

    local pools = GameConfig.COMMENTARY
    local pool  = pools[commentaryType] or pools.Normal
    return randomFrom(pool)
end

-- Typewriter animation: write one character at a time
local function typewriterAsync(label: TextLabel, text: string)
    _isTyping = true
    label.Text = ""
    label.TextTransparency = 0

    for i = 1, #text do
        if not _isTyping then break end
        label.Text = string.sub(text, 1, i)
        task.wait(0.035)  -- ~28 chars per second
    end
    _isTyping = false
end

-- Fade the label out
local function fadeOut(label: TextLabel, delay: number)
    task.delay(delay, function()
        if not label or not label.Parent then return end
        TweenService:Create(label,
            TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { TextTransparency = 1 }
        ):Play()
    end)
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function CommentarySystem.init()
    -- Listen for commentary signals
    SignalBus:Connect(Enums.Signal.CommentaryFire, function(commentaryType: string, customText: string?)
        CommentarySystem.show(commentaryType, customText)
    end)
    print("[CommentarySystem] Initialised.")
end

--- Assign the TextLabel that commentary will write into.
--- Called by MatchHUDController after it builds the HUD.
---@param label TextLabel
function CommentarySystem.setLabel(label: TextLabel)
    _label = label
end

--- Display a commentary line.
---@param commentaryType string   — matches GameConfig.COMMENTARY pool key
---@param customText     string?  — override text (optional)
function CommentarySystem.show(commentaryType: string, customText: string?)
    if not _label then return end
    local line = pickLine(commentaryType, customText)
    if line == "" then return end

    -- Cancel any in-progress typewriter
    _isTyping = false
    task.wait()  -- let previous task finish its current character

    task.spawn(function()
        if not _label then return end
        typewriterAsync(_label, line)
        fadeOut(_label, _displayTime)
    end)
end

return CommentarySystem
