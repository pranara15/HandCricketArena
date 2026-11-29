--[[
    TeamMatchController.lua
    ══════════════════════════════════════════════════════════════════
    Phase 5: Client-Side Controller for Team Match Lifecycle.

    WHY THIS MODULE EXISTS:
      Handles the Team Ready screen shown after a team match is assembled
      (TeamMatchFound event). Manages team quick-chat communication panel
      during match play. Bridges TeamMatchStart event to MatchHUDController.

    HOW IT CONNECTS:
      NetworkManager (RemoteEvent bridge)
          TeamMatchFound     → showTeamReadyScreen()
          TeamReadyUpdate    → updateReadySlots()
          TeamMatchStart     → handoff to MatchHUDController
          TeamCommunicationBroadcast → showTeamChatMessage()

    Location in Studio: StarterPlayer > StarterPlayerScripts > Controllers > TeamMatchController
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

local DEFAULT_TEAM_COMM = {
    { Id = "go_big",     Text = "GO BIG!",      Icon = "💥" },
    { Id = "play_safe",  Text = "PLAY SAFE!",   Icon = "🛡️" },
    { Id = "your_call",  Text = "YOUR CALL!",   Icon = "👋" },
    { Id = "nice",       Text = "NICE!",         Icon = "👏" },
    { Id = "good_one",   Text = "GOOD ONE!",    Icon = "🎯" },
    { Id = "we_got_this",Text = "WE GOT THIS!", Icon = "💪" },
    { Id = "focus",      Text = "FOCUS!",        Icon = "🎯" },
    { Id = "good_luck",  Text = "GOOD LUCK!",   Icon = "🍀" },
}

local TeamMatchController = {}

local _currentMatchData: table? = nil
local _chatMessageThread: thread? = nil
local _isInTeamMatch = false

-- ─── Internal: Get panels ─────────────────────────────────────────────────────

local function getTeamReadyPanel(): ScreenGui?
    return GUI:FindFirstChild("TeamReadyPanel") :: ScreenGui?
end

local function getTeamCommPanel(): ScreenGui?
    return GUI:FindFirstChild("TeamCommPanel") :: ScreenGui?
end

-- ─── Team Ready Screen ────────────────────────────────────────────────────────

local function buildReadySlot(parent: Frame, displayName: string, isYou: boolean, yPos: number): Frame
    local sf = Instance.new("Frame")
    sf.Name = "Slot_" .. displayName:gsub("%s", "_")
    sf.Size = UDim2.new(1, -20, 0, 44)
    sf.Position = UDim2.new(0, 10, 0, yPos)
    sf.BackgroundColor3 = Color3.fromRGB(18, 28, 60)
    sf.BackgroundTransparency = 0.2
    sf.BorderSizePixel = 0
    sf.Parent = parent
    Instance.new("UICorner", sf).CornerRadius = UDim.new(0, 8)

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Name = "PlayerName"
    nameLabel.Size = UDim2.new(0.65, 0, 1, 0)
    nameLabel.Position = UDim2.new(0, 10, 0, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = (isYou and "⭐ " or "") .. displayName
    nameLabel.TextColor3 = isYou and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(220, 220, 220)
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextScaled = true
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left
    nameLabel.Parent = sf

    local readyLabel = Instance.new("TextLabel")
    readyLabel.Name = "ReadyStatus"
    readyLabel.Size = UDim2.new(0.3, 0, 1, 0)
    readyLabel.Position = UDim2.new(0.7, 0, 0, 0)
    readyLabel.BackgroundTransparency = 1
    readyLabel.Text = "⏳ Waiting"
    readyLabel.TextColor3 = Color3.fromRGB(200, 150, 50)
    readyLabel.Font = Enum.Font.GothamBold
    readyLabel.TextScaled = true
    readyLabel.Parent = sf

    return sf
end

--- Show the team ready screen with all team member slots.
---@param matchData table  { MatchId, QueueType, MatchMode, TeamA, TeamB, YourTeam, Timeout }
local function showTeamReadyScreen(matchData: table)
    _currentMatchData = matchData

    local sg = GUI:WaitForChild("TeamReadyPanel", 5) :: ScreenGui?
    if not sg then return end

    sg.Enabled = true
    local bg = sg:FindFirstChild("BG")
    if not bg then return end

    -- Set title
    local title = bg:FindFirstChild("Title") :: TextLabel?
    if title then
        local modeLabel = matchData.QueueType == "Team3v3" and "3v3 QUICK MATCH" or "2v2 QUICK MATCH"
        title.Text = "🔥 " .. modeLabel .. " — MATCH FOUND!"
    end

    -- Countdown
    local countdown = bg:FindFirstChild("Countdown") :: TextLabel?
    if countdown then
        local remaining = matchData.Timeout or 30
        task.spawn(function()
            while sg.Enabled and remaining > 0 do
                countdown.Text = ("Starting in: %ds"):format(remaining)
                task.wait(1)
                remaining -= 1
            end
            if countdown then countdown.Text = "Starting..." end
        end)
    end

    -- Populate team A slots
    local teamAFrame = bg:FindFirstChild("TeamAFrame")
    if teamAFrame then
        -- Clear existing slots
        for _, child in ipairs(teamAFrame:GetChildren()) do
            if child:IsA("Frame") then child:Destroy() end
        end
        for i, name in ipairs(matchData.TeamA or {}) do
            local isYou = (name == LocalPlayer.DisplayName)
            buildReadySlot(teamAFrame, name, isYou, (i-1) * 54)
        end
    end

    -- Populate team B slots
    local teamBFrame = bg:FindFirstChild("TeamBFrame")
    if teamBFrame then
        for _, child in ipairs(teamBFrame:GetChildren()) do
            if child:IsA("Frame") then child:Destroy() end
        end
        for i, name in ipairs(matchData.TeamB or {}) do
            local isYou = (name == LocalPlayer.DisplayName)
            buildReadySlot(teamBFrame, name, isYou, (i-1) * 54)
        end
    end

    -- Pop animation
    if bg:IsA("CanvasGroup") then
        bg.GroupTransparency = 1
        TweenUtil.play(bg, "Elastic", { GroupTransparency = 0 })
    end

    -- Wire ready button
    local readyBtn = bg:FindFirstChild("ReadyBtn") :: TextButton?
    if readyBtn then
        readyBtn.Activated:Connect(function()
            readyBtn.Text = "✓ READY!"
            readyBtn.BackgroundColor3 = Color3.fromRGB(40, 150, 60)
            readyBtn.Active = false
            NetworkManager.fireServer(Enums.RemoteEvent.TeamReadyToggle, { MatchId = matchData.MatchId })
        end)
    end

    SignalBus:Fire(Enums.Signal.UIToggle, Enums.Panel.TeamReady, true)
end

local function hideTeamReadyScreen()
    local sg = GUI:FindFirstChild("TeamReadyPanel") :: ScreenGui?
    if not sg then return end

    local bg = sg:FindFirstChild("BG")
    if bg and bg:IsA("CanvasGroup") then
        TweenUtil.play(bg, "Smooth", { GroupTransparency = 1 })
        task.delay(0.3, function() sg.Enabled = false end)
    else
        sg.Enabled = false
    end
    SignalBus:Fire(Enums.Signal.UIToggle, Enums.Panel.TeamReady, false)
end

--- Update the ready state indicators in the team ready screen.
---@param readyData table  { [DisplayName]: boolean }
local function updateReadySlots(readyData: table)
    local sg = GUI:FindFirstChild("TeamReadyPanel") :: ScreenGui?
    if not sg or not sg.Enabled then return end

    local bg = sg:FindFirstChild("BG")
    if not bg then return end

    local function updateFrame(frame: Instance)
        for _, slot in ipairs(frame:GetChildren()) do
            if not slot:IsA("Frame") then continue end
            local nameLabel = slot:FindFirstChild("PlayerName") :: TextLabel?
            local readyLabel = slot:FindFirstChild("ReadyStatus") :: TextLabel?
            if not nameLabel or not readyLabel then continue end

            -- Strip the star prefix for matching
            local rawName = nameLabel.Text:gsub("⭐ ", "")
            local isReady = readyData[rawName]
            if isReady == true then
                readyLabel.Text = "✓ READY"
                readyLabel.TextColor3 = Color3.fromRGB(52, 200, 80)
            elseif isReady == false then
                readyLabel.Text = "⏳ Waiting"
                readyLabel.TextColor3 = Color3.fromRGB(200, 150, 50)
            end
        end
    end

    local teamAFrame = bg:FindFirstChild("TeamAFrame")
    local teamBFrame = bg:FindFirstChild("TeamBFrame")
    if teamAFrame then updateFrame(teamAFrame) end
    if teamBFrame then updateFrame(teamBFrame) end
end

-- ─── Team Communication Panel ─────────────────────────────────────────────────

--- Show a quick-chat toast on screen (visible to teammates only).
---@param senderName string
---@param messageId string
local function showTeamChatMessage(senderName: string, messageId: string)
    -- Find message text from config
    local msgText = messageId or "..."
    local msgIcon = "💬"
    local comms = (GameConfig and GameConfig.TEAM_COMMUNICATION) or DEFAULT_TEAM_COMM or {}
    if type(comms) == "table" then
        for _, comm in ipairs(comms) do
            if comm and comm.Id == messageId then
                msgText = comm.Text or messageId
                msgIcon = comm.Icon or "💬"
                break
            end
        end
    end

    local notifySG = GUI:FindFirstChild("NotificationFrame") :: ScreenGui?
    if not notifySG then return end

    local container = notifySG:FindFirstChild("Container") :: Frame?
    if not container then return end

    -- Create team chat toast (visually distinct from regular notifications)
    local toast = Instance.new("Frame")
    toast.Size = UDim2.new(1, 0, 0, 50)
    toast.BackgroundColor3 = Color3.fromRGB(30, 80, 160)
    toast.BackgroundTransparency = 0.1
    toast.BorderSizePixel = 0
    toast.LayoutOrder = 1
    toast.Parent = container
    Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 10)

    local msgLabel = Instance.new("TextLabel")
    msgLabel.Size = UDim2.new(1, -10, 1, 0)
    msgLabel.Position = UDim2.new(0, 5, 0, 0)
    msgLabel.BackgroundTransparency = 1
    msgLabel.Text = ("%s %s: %s %s"):format("👥", senderName or "Teammate", msgIcon, msgText)
    msgLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    msgLabel.Font = Enum.Font.GothamBold
    msgLabel.TextScaled = true
    msgLabel.TextXAlignment = Enum.TextXAlignment.Left
    msgLabel.Parent = toast

    -- Auto-dismiss after 3 seconds
    task.delay(3, function()
        if toast and toast.Parent then
            TweenService:Create(toast, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
            task.delay(0.3, function() toast:Destroy() end)
        end
    end)
end

--- Toggle the team communication quick-chat panel visibility.
local function toggleTeamCommPanel(show: boolean)
    local sg = GUI:FindFirstChild("TeamCommPanel") :: ScreenGui?
    if not sg then return end
    sg.Enabled = show
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function TeamMatchController.init()
    -- TeamMatchFound: assembled team (all players confirmed, no accept/decline)
    SignalBus:Connect((Enums and Enums.Signal and Enums.Signal.TeamMatchAssembled) or "TeamMatchAssembled", function(matchData: table)
        showTeamReadyScreen(matchData)
    end)

    -- TeamReadyUpdate: update ready state in the slots
    SignalBus:Connect((Enums and Enums.Signal and Enums.Signal.TeamReadyChanged) or "TeamReadyChanged", function(readyData: table)
        updateReadySlots(readyData)
    end)

    -- TeamMatchBegun: hide ready screen, begin match
    SignalBus:Connect((Enums and Enums.Signal and Enums.Signal.TeamMatchBegun) or "TeamMatchBegun", function(matchData: table)
        hideTeamReadyScreen()
        _isInTeamMatch = true
        SignalBus:Fire(
            (Enums and Enums.Signal and Enums.Signal.UIToggle) or "UIToggle",
            (Enums and Enums.Panel and Enums.Panel.TeamScore) or "TeamScore",
            true,
            matchData
        )
    end)

    -- TeamCommReceived: show quick-chat toast
    SignalBus:Connect((Enums and Enums.Signal and Enums.Signal.TeamCommReceived) or "TeamCommReceived", function(data: table)
        if data and data.SenderName and data.MessageId then
            showTeamChatMessage(data.SenderName, data.MessageId)
        end
    end)

    -- PlayerStateChanged: clean up when returning to idle
    SignalBus:Connect((Enums and Enums.Signal and Enums.Signal.PlayerStateChanged) or "PlayerStateChanged", function(newState: string)
        if newState == ((Enums and Enums.PlayerState and Enums.PlayerState.Idle) or "Idle") then
            hideTeamReadyScreen()
            toggleTeamCommPanel(false)
            _isInTeamMatch = false
            _currentMatchData = nil
        end
    end)

    -- Wire comm buttons (if panel exists)
    task.delay(2, function()
        local commSg = GUI:WaitForChild("TeamCommPanel", 8) :: ScreenGui?
        if not commSg then return end

        local bg = commSg:FindFirstChild("BG") :: Frame?
        if not bg then return end

        local comms = (GameConfig and GameConfig.TEAM_COMMUNICATION) or DEFAULT_TEAM_COMM or {}
        if type(comms) == "table" then
            for _, comm in ipairs(comms) do
                if comm and comm.Id then
                    local btn = bg:FindFirstChild("Comm_" .. comm.Id) :: TextButton?
                    if btn then
                        btn.Activated:Connect(function()
                            if not _currentMatchData then return end
                            local reName = (Enums and Enums.RemoteEvent and Enums.RemoteEvent.TeamCommunication) or "TeamCommunication"
                            NetworkManager.fireServer(reName, {
                                MatchId   = _currentMatchData.MatchId,
                                MessageId = comm.Id,
                            })
                        end)
                    end
                end
            end
        end
    end)

    print("[TeamMatchController] Initialized. Team ready screen and quick-chat active.")
end

--- Get whether the local player is currently in a team match.
---@return boolean
function TeamMatchController.isInTeamMatch(): boolean
    return _isInTeamMatch
end

return TeamMatchController
