--[[
    LoadingScreenController.client.lua
    ══════════════════════════════════════════════════════════════════
    Cinematic Animated Loading Screen & Match Results Controller for Phase 2B/3.

    WHY THIS MODULE EXISTS:
      Manages the full-screen cinematic loading sequence during teleportation into
      matches, displaying the Opponent Card, Match Type, animated progress bar,
      rotating pro tips, and smooth screen fades. Also handles the Match Results
      Screen and Play Again / Return to Lobby flow.

    HOW IT CONNECTS:
      NetworkManager (SignalBus) ──> LoadingScreenController (this file)
                                         ├─ listens for LoadingScreenToggle / MatchEnd
                                         └─ fires PlayAgainRequest to NetworkManager

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > LoadingScreenController
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig  = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local TweenUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))
local SoundUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("SoundUtil"))

local NetworkManager = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))

local LocalPlayer = Players.LocalPlayer
local GUI         = LocalPlayer.PlayerGui

local LoadingScreenController = {}
local _activeTipThread: thread? = nil

-- ─── Helper Functions ─────────────────────────────────────────────────────────

local function getLoadingGui(): ScreenGui?
    return GUI:WaitForChild("LoadingScreenPanel", 5) :: ScreenGui?
end

local function getResultsGui(): ScreenGui?
    return GUI:WaitForChild("ResultsPanel", 5) :: ScreenGui?
end

local function startTipRotator(tipLabel: TextLabel)
    local tips = GameConfig.LOADING_SCREEN.TIPS or { "Practice hard!" }
    local tipIndex = 1

    if _activeTipThread then task.cancel(_activeTipThread) end

    _activeTipThread = task.spawn(function()
        while true do
            tipLabel.Text = tips[tipIndex]
            tipIndex = (tipIndex % #tips) + 1
            task.wait(4)
        end
    end)
end

-- ─── Loading Screen Open / Close ───────────────────────────────────────────────

local function openLoadingScreen(data: table)
    local sg = getLoadingGui()
    if not sg then return end
    sg.Enabled = true

    local bg = sg:FindFirstChild("BG")
    if not bg then return end

    local header = bg:FindFirstChild("MatchTypeHeader") :: TextLabel?
    if header then
        header.Text = "🏏 " .. (data.QueueType or "Casual"):upper() .. " MATCH"
    end

    local card = bg:FindFirstChild("OpponentCard")
    if card then
        local oppName = card:FindFirstChild("OpponentName") :: TextLabel?
        if oppName then oppName.Text = data.OpponentName or "Opponent" end

        local avatarImg = card:FindFirstChild("OpponentAvatar") :: ImageLabel?
        if avatarImg and data.OpponentId then
            task.spawn(function()
                local thumb = Players:GetUserThumbnailAsync(
                    data.OpponentId,
                    Enum.ThumbnailType.HeadShot,
                    Enum.ThumbnailSize.Size100x100
                )
                if avatarImg then avatarImg.Image = thumb end
            end)
        end
    end

    local tipsBox = bg:FindFirstChild("TipsBox")
    if tipsBox then
        local tipText = tipsBox:FindFirstChild("TipText") :: TextLabel?
        if tipText then startTipRotator(tipText) end
    end

    local barBg = bg:FindFirstChild("LoadingBarBg")
    if barBg then
        local barFill = barBg:FindFirstChild("LoadingBarFill") :: Frame?
        if barFill then
            barFill.Size = UDim2.new(0, 0, 1, 0)
            local duration = GameConfig.TELEPORT.SIMULATED_LOAD_TIME or 4.5
            TweenService:Create(barFill, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Size = UDim2.new(1, 0, 1, 0)
            }):Play()
        end
    end

    -- Fade In
    bg.BackgroundTransparency = 1
    TweenUtil.play(bg, "Smooth", { BackgroundTransparency = 0 })
end

local function closeLoadingScreen()
    if _activeTipThread then
        task.cancel(_activeTipThread)
        _activeTipThread = nil
    end

    local sg = getLoadingGui()
    if not sg or not sg.Enabled then return end

    local bg = sg:FindFirstChild("BG")
    if bg then
        local tween = TweenUtil.play(bg, "Smooth", { BackgroundTransparency = 1 })
        tween.Completed:Connect(function()
            sg.Enabled = false
        end)
    else
        sg.Enabled = false
    end
end

-- ─── Match Results Screen ───────────────────────────────────────────────────────

local function showResultsScreen(resultsData: table)
    closeLoadingScreen()

    local sg = getResultsGui()
    if not sg then return end
    sg.Enabled = true

    local bg = sg:FindFirstChild("BG")
    if not bg then return end

    local titleLabel = bg:FindFirstChild("Title") :: TextLabel?
    local winnerLabel = bg:FindFirstChild("WinnerText") :: TextLabel?

    if resultsData.IsWinner then
        if titleLabel then titleLabel.Text = "🏆 VICTORY!" end
        if winnerLabel then winnerLabel.Text = "Congratulations! You Won!" end
    elseif resultsData.IsDraw then
        if titleLabel then titleLabel.Text = "🤝 MATCH DRAWN!" end
        if winnerLabel then winnerLabel.Text = "It's a draw!" end
    else
        if titleLabel then titleLabel.Text = "💔 DEFEAT" end
        if winnerLabel then winnerLabel.Text = (resultsData.WinnerName or "Opponent") .. " Won." end
    end

    if bg:IsA("CanvasGroup") then
        bg.GroupTransparency = 1
        bg.Size = UDim2.new(0, 420, 0, 300)
        TweenUtil.play(bg, "Spring", {
            GroupTransparency = 0,
            Size = UDim2.new(0, 500, 0, 360),
        })
    else
        bg.BackgroundTransparency = 1
        bg.Size = UDim2.new(0, 420, 0, 300)
        TweenUtil.play(bg, "Spring", {
            BackgroundTransparency = 0.05,
            Size = UDim2.new(0, 500, 0, 360),
        })
    end

    -- Wire Results Buttons
    local playAgainBtn  = bg:FindFirstChild("PlayAgainBtn") :: TextButton?
    local returnLobbyBtn = bg:FindFirstChild("ReturnLobbyBtn") :: TextButton?

    if playAgainBtn then
        playAgainBtn.Activated:Connect(function()
            sg.Enabled = false
            NetworkManager.fireServer(Enums.RemoteEvent.PlayAgainRequest, {
                MatchId   = resultsData.MatchId,
                PlayAgain = true,
            })
        end)
    end

    if returnLobbyBtn then
        returnLobbyBtn.Activated:Connect(function()
            sg.Enabled = false
            NetworkManager.fireServer(Enums.RemoteEvent.PlayAgainRequest, {
                MatchId   = resultsData.MatchId,
                PlayAgain = false,
            })
        end)
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function LoadingScreenController.init()
    SignalBus:Connect(Enums.Signal.LoadingScreenToggle, function(show: boolean, data: table?)
        if show then
            openLoadingScreen(data or {})
        else
            closeLoadingScreen()
        end
    end)

    SignalBus:Connect("MatchEnd", function(resultsData: table)
        showResultsScreen(resultsData)
    end)

    print("[LoadingScreenController] Initialized with cinematic loading & results support.")
end

return LoadingScreenController
