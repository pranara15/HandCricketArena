--[[
    QueueUIController.client.lua
    ══════════════════════════════════════════════════════════════════
    Manages Queue UI panels, Searching Status, and Match Found Modal for Phase 2.

    HOW IT CONNECTS:
      NetworkManager (SignalBus) ──> QueueUIController (this file)
                                         ├─ Updates QueuePanel
                                         ├─ Handles MatchFound Modal (Accept/Decline)
                                         └─ Plays SFX via SoundUtil

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > QueueUIController
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig  = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local TweenUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))
local SoundUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("SoundUtil"))

local NetworkManager = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))

local LocalPlayer = Players.LocalPlayer
local GUI         = LocalPlayer.PlayerGui

local QueueUIController = {}

local _queuePanelOpen = false
local _currentQueueType = "Ranked"  -- Phase 5: Default is Ranked (Casual removed)
local _activeMatchId: string? = nil
local _countdownThread: thread? = nil

-- Sounds
local _sndMatchFound: Sound?
local _sndAccept: Sound?
local _sndDecline: Sound?
local _sndTick: Sound?
local _sndClick: Sound?

-- ─── Sound Initialization ───────────────────────────────────────────────────────
local function initSounds()
    local audio = GameConfig.AUDIO
    if audio.MatchFound and audio.MatchFound.Id ~= "" then
        _sndMatchFound = SoundUtil.create(GUI, audio.MatchFound, "SFX_MatchFound")
    end
    if audio.AcceptMatch and audio.AcceptMatch.Id ~= "" then
        _sndAccept = SoundUtil.create(GUI, audio.AcceptMatch, "SFX_AcceptMatch")
    end
    if audio.DeclineMatch and audio.DeclineMatch.Id ~= "" then
        _sndDecline = SoundUtil.create(GUI, audio.DeclineMatch, "SFX_DeclineMatch")
    end
    if audio.QueueTick and audio.QueueTick.Id ~= "" then
        _sndTick = SoundUtil.create(GUI, audio.QueueTick, "SFX_QueueTick")
    end
    if audio.QueueClick and audio.QueueClick.Id ~= "" then
        _sndClick = SoundUtil.create(GUI, audio.QueueClick, "SFX_QueueClick")
    end
end

local function playSFX(sound: Sound?)
    if sound then SoundUtil.play(sound) end
end

-- ─── Queue Panel Control ──────────────────────────────────────────────────────
local function openQueuePanel(queueType: string?)
    _currentQueueType = queueType or "Ranked"  -- Phase 5: fallback to Ranked, not Casual
    _queuePanelOpen = true

    local sg = GUI:WaitForChild("QueuePanel", 5) :: ScreenGui?
    if not sg then return end
    sg.Enabled = true

    local bg = sg:FindFirstChild("BG")
    if bg then
        local queueName = bg:FindFirstChild("QueueName") :: TextLabel?
        local status    = bg:FindFirstChild("StatusText") :: TextLabel?
        local countText = bg:FindFirstChild("CountdownText") :: TextLabel?

        if queueName then
            local label = _currentQueueType == "Ranked" and "🏆 Ranked 1v1"
                or _currentQueueType == "Team2v2" and "🔥 Team 2v2"
                or _currentQueueType == "Team3v3" and "⚡ Team 3v3"
                or _currentQueueType
            queueName.Text = label
        end
        if status    then status.Text    = "Searching for a match..." end
        if countText then countText.Text = "⏱  Est. Wait: --:--" end

        local joinBtn   = bg:FindFirstChild("JoinBtn")   :: TextButton?
        local cancelBtn = bg:FindFirstChild("CloseBtn")  :: TextButton?

        if joinBtn then joinBtn.Visible = false end
        if cancelBtn then
            cancelBtn.Visible = true
            cancelBtn.Size = UDim2.new(0.6, 0, 0, 42)
            cancelBtn.Position = UDim2.new(0.2, 0, 1, -54)
            cancelBtn.Text = "✕  CANCEL QUEUE"
            cancelBtn.BackgroundColor3 = Color3.fromRGB(150, 35, 35)
        end

        if bg:IsA("CanvasGroup") then
            bg.GroupTransparency = 1
            bg.Size = UDim2.new(0, 380, 0, 255)
            TweenUtil.play(bg, "Spring", {
                GroupTransparency = 0,
                Size = UDim2.new(0, 420, 0, 280),
            })
        else
            bg.BackgroundTransparency = 1
            bg.Size = UDim2.new(0, 380, 0, 255)
            TweenUtil.play(bg, "Spring", {
                BackgroundTransparency = 0.08,
                Size = UDim2.new(0, 420, 0, 280),
            })
        end
    end
end

local function closeQueuePanel()
    _queuePanelOpen = false
    local sg = GUI:FindFirstChild("QueuePanel") :: ScreenGui?
    if not sg then return end

    local bg = sg:FindFirstChild("BG")
    if bg then
        if bg:IsA("CanvasGroup") then
            TweenUtil.play(bg, "Smooth", { GroupTransparency = 1, Size = UDim2.new(0, 360, 0, 240) })
        else
            TweenUtil.play(bg, "Smooth", { BackgroundTransparency = 1, Size = UDim2.new(0, 360, 0, 240) })
        end
        task.delay(0.35, function()
            if not _queuePanelOpen then
                sg.Enabled = false
            end
        end)
    else
        sg.Enabled = false
    end
end

-- ─── Match Found Modal Control ────────────────────────────────────────────────
local function showMatchFoundModal(matchData: table)
    closeQueuePanel()
    _activeMatchId = matchData.MatchId

    local sg = GUI:WaitForChild("MatchFoundPanel", 5) :: ScreenGui?
    if not sg then return end
    sg.Enabled = true

    playSFX(_sndMatchFound)

    local bg = sg:FindFirstChild("BG")
    if not bg then return end

    local oppFrame = bg:FindFirstChild("OpponentFrame")
    if oppFrame then
        local nameLabel = oppFrame:FindFirstChild("OpponentName") :: TextLabel?
        if nameLabel then nameLabel.Text = matchData.OpponentName or "Player" end

        local avatarImg = oppFrame:FindFirstChild("OpponentAvatar") :: ImageLabel?
        if avatarImg and matchData.OpponentId then
            task.spawn(function()
                local thumb = Players:GetUserThumbnailAsync(
                    matchData.OpponentId,
                    Enum.ThumbnailType.HeadShot,
                    Enum.ThumbnailSize.Size100x100
                )
                if avatarImg then avatarImg.Image = thumb end
            end)
        end
    end

    local acceptBtn  = bg:FindFirstChild("AcceptBtn") :: TextButton?
    local declineBtn = bg:FindFirstChild("DeclineBtn") :: TextButton?
    local timerBarFill = bg:FindFirstChild("TimerBarBg") and bg.TimerBarBg:FindFirstChild("TimerBarFill") :: Frame?
    local countdownLabel = bg:FindFirstChild("CountdownText") :: TextLabel?

    if acceptBtn then
        acceptBtn.Text = "✓  ACCEPT"
        acceptBtn.BackgroundColor3 = Color3.fromRGB(52, 200, 90)
        acceptBtn.Active = true
    end

    if declineBtn then
        declineBtn.Text = "✕  DECLINE"
        declineBtn.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
        declineBtn.Active = true
    end

    -- Pop animation
    if bg:IsA("CanvasGroup") then
        bg.GroupTransparency = 1
        bg.Size = UDim2.new(0, 400, 0, 280)
        TweenUtil.play(bg, "Elastic", {
            GroupTransparency = 0,
            Size = UDim2.new(0, 460, 0, 320),
        })
    else
        bg.BackgroundTransparency = 1
        bg.Size = UDim2.new(0, 400, 0, 280)
        TweenUtil.play(bg, "Elastic", {
            BackgroundTransparency = 0.05,
            Size = UDim2.new(0, 460, 0, 320),
        })
    end

    -- 10-Second Countdown Animation
    if _countdownThread then task.cancel(_countdownThread) end
    local duration = matchData.TimeLimit or 10
    local startTime = os.clock()

    if timerBarFill then
        timerBarFill.Size = UDim2.new(1, 0, 1, 0)
        TweenService:Create(timerBarFill, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
            Size = UDim2.new(0, 0, 1, 0)
        }):Play()
    end

    _countdownThread = task.spawn(function()
        for i = duration, 1, -1 do
            if countdownLabel then
                countdownLabel.Text = ("⏱  %ds to accept"):format(i)
            end
            playSFX(_sndTick)
            task.wait(1)
        end
    end)
end

local function hideMatchFoundModal()
    if _countdownThread then
        task.cancel(_countdownThread)
        _countdownThread = nil
    end

    local sg = GUI:FindFirstChild("MatchFoundPanel") :: ScreenGui?
    if not sg then return end

    local bg = sg:FindFirstChild("BG")
    if bg then
        if bg:IsA("CanvasGroup") then
            TweenUtil.play(bg, "Smooth", { GroupTransparency = 1, Size = UDim2.new(0, 400, 0, 280) })
        else
            TweenUtil.play(bg, "Smooth", { BackgroundTransparency = 1, Size = UDim2.new(0, 400, 0, 280) })
        end
        task.delay(0.3, function()
            sg.Enabled = false
        end)
    else
        sg.Enabled = false
    end
    _activeMatchId = nil
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function QueueUIController.init()
    initSounds()

    -- Wire Play Button from HUD / Station prompts via SignalBus
    SignalBus:Connect(Enums.Signal.UIToggle, function(panel, open, extra)
        if panel ~= Enums.Panel.Queue then return end
        if open then
            openQueuePanel(extra)
        else
            closeQueuePanel()
        end
    end)

    -- Wire Queue UI buttons
    task.delay(1, function()
        local sg = GUI:WaitForChild("QueuePanel", 10) :: ScreenGui?
        if not sg then return end
        local bg = sg:FindFirstChild("BG")
        if not bg then return end

        local joinBtn   = bg:FindFirstChild("JoinBtn")   :: TextButton?
        local cancelBtn = bg:FindFirstChild("CloseBtn")  :: TextButton?

        if joinBtn then
            joinBtn.Activated:Connect(function()
                playSFX(_sndClick)
                NetworkManager.fireServer(Enums.RemoteEvent.JoinQueue, _currentQueueType)
            end)
        end

        if cancelBtn then
            cancelBtn.Activated:Connect(function()
                playSFX(_sndClick)
                NetworkManager.fireServer(Enums.RemoteEvent.LeaveQueue)
                closeQueuePanel()
            end)
        end

        -- Wire MatchFound Modal Buttons
        local matchSg = GUI:WaitForChild("MatchFoundPanel", 10) :: ScreenGui?
        if matchSg then
            local matchBg = matchSg:FindFirstChild("BG")
            if matchBg then
                local acceptBtn  = matchBg:FindFirstChild("AcceptBtn") :: TextButton?
                local declineBtn = matchBg:FindFirstChild("DeclineBtn") :: TextButton?

                if acceptBtn then
                    acceptBtn.Activated:Connect(function()
                        if not _activeMatchId then return end
                        playSFX(_sndAccept)
                        acceptBtn.Text = "✓  ACCEPTED"
                        acceptBtn.BackgroundColor3 = Color3.fromRGB(40, 140, 60)
                        acceptBtn.Active = false

                        NetworkManager.fireServer(Enums.RemoteEvent.MatchResponse, {
                            MatchId  = _activeMatchId,
                            Accepted = true,
                        })
                    end)
                end

                if declineBtn then
                    declineBtn.Activated:Connect(function()
                        if not _activeMatchId then return end
                        playSFX(_sndDecline)
                        declineBtn.Text = "✕  DECLINED"
                        declineBtn.BackgroundColor3 = Color3.fromRGB(120, 30, 30)
                        declineBtn.Active = false

                        NetworkManager.fireServer(Enums.RemoteEvent.MatchResponse, {
                            MatchId  = _activeMatchId,
                            Accepted = false,
                        })
                        hideMatchFoundModal()
                    end)
                end
            end
        end
    end)

    -- Listen for server status updates via SignalBus (bridged by NetworkManager)
    SignalBus:Connect(Enums.Signal.QueueTimerTick, function(data: table)
        if typeof(data) ~= "table" then return end

        if data.Status == "Searching" then
            if not _queuePanelOpen then
                openQueuePanel(data.QueueType)
            end

            local sg = GUI:FindFirstChild("QueuePanel") :: ScreenGui?
            if not sg or not sg.Enabled then return end

            local bg = sg:FindFirstChild("BG")
            if not bg then return end

            local queueName      = bg:FindFirstChild("QueueName")     :: TextLabel?
            local statusLabel    = bg:FindFirstChild("StatusText")    :: TextLabel?
            local countdownLabel = bg:FindFirstChild("CountdownText") :: TextLabel?

            if queueName and data.QueueType then
                local label = data.QueueType == "Ranked" and "🏆 Ranked 1v1"
                    or data.QueueType == "Team2v2" and "🔥 Team 2v2"
                    or data.QueueType == "Team3v3" and "⚡ Team 3v3"
                    or (data.QueueType .. " Queue")
                queueName.Text = label
            end

            if statusLabel then
                local count = data.QueueSize or 1
                local needed = data.TotalNeeded or 2
                statusLabel.Text = ("Searching for players (%d/%d in queue)..."):format(count, needed)
            end

            if countdownLabel then
                local est = data.EstimatedWait or 10
                local mins = math.floor(est / 60)
                local secs = est % 60
                countdownLabel.Text = ("⏱  Est. Wait: %d:%02d"):format(mins, secs)
            end
        elseif data.Status == "Idle" then
            closeQueuePanel()
        end
    end)

    -- Listen for Match Found event
    SignalBus:Connect(Enums.Signal.MatchFound, function(matchData: table)
        showMatchFoundModal(matchData)
    end)

    -- Listen for Match Declined event
    SignalBus:Connect(Enums.Signal.MatchDeclined, function(data: table)
        hideMatchFoundModal()
    end)

    -- Listen for PlayerStateChanged
    SignalBus:Connect((Enums.Signal and Enums.Signal.PlayerStateChanged) or "PlayerStateChanged", function(newState: string)
        if newState == ((Enums.PlayerState and Enums.PlayerState.Idle) or "Idle") then
            hideMatchFoundModal()
            closeQueuePanel()
        end
    end)

    -- Phase 5: Listen for TeamMatchFound (bridges to TeamMatchController via SignalBus)
    SignalBus:Connect((Enums.Signal and Enums.Signal.TeamMatchAssembled) or "TeamMatchAssembled", function(matchData: table)
        -- Queue panel closes when team match assembled
        closeQueuePanel()
    end)

    print("[QueueUIController] Initialized with full Matchmaking & MatchFound UI support.")
end

return QueueUIController

