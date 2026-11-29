local target = game.StarterPlayer.StarterPlayerScripts.UI.HUDController
if not target then
    local parent = game.StarterPlayer.StarterPlayerScripts.UI
    target = Instance.new("ModuleScript")
    target.Name = "HUDController"
    target.Parent = parent
end
target.Source = [====[
--[[
    HUDController.client.lua
    ══════════════════════════════════════════════════════════════════
    Manages the LobbyHUD ScreenGui:
      • Populates the ProfilePanel (avatar thumbnail, username, level)
      • Populates the StatsBar (coins, wins, rank — from RemoteFunction)
      • Wires all ButtonTray buttons to their respective actions
      • Handles Tab → toggle HUD visibility via SignalBus
      • Phase 6: Shows/hides VIP badge + Coin Boost indicator

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > HUDController
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local ThumbnailType     = Enum.ThumbnailType
local ThumbnailSize     = Enum.ThumbnailSize

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local MathUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("MathUtil"))
local TweenUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))

local LocalPlayer = Players.LocalPlayer
local GUI         = LocalPlayer.PlayerGui

local HUDController = {}

local function getHUD(): ScreenGui
    return GUI:WaitForChild("LobbyHUD", 10) :: ScreenGui
end

-- ─── Populate Profile Panel ───────────────────────────────────────────────────
local function populateProfile(profile: { [string]: any })
    local hud     = getHUD()
    if not hud then return end
    local panel   = hud:FindFirstChild("ProfilePanel")
    if not panel  then return end

    -- Avatar thumbnail
    local avatar = panel:FindFirstChild("Avatar") :: ImageLabel?
    if avatar then
        local thumbUrl = Players:GetUserThumbnailAsync(
            profile.UserId,
            ThumbnailType.HeadShot,
            ThumbnailSize.Size100x100
        )
        avatar.Image = thumbUrl
    end

    -- Username
    local nameLabel = panel:FindFirstChild("Username") :: TextLabel?
    if nameLabel then
        nameLabel.Text = profile.Username
    end

    -- Level badge
    local lvlBadge = panel:FindFirstChild("LevelBadge")
    if lvlBadge then
        local lvlText = lvlBadge:FindFirstChild("LevelText") :: TextLabel?
        if lvlText then
            lvlText.Text = "⭐ LVL " .. (profile.Level or 1)
        end
    end

    -- Phase 6: Position VIPBadge next to level badge
    -- VIPBadge visibility is managed by updateVIPBadge() below.
    -- If profile carries MonetizationData, apply immediately.
    if profile.MonetizationData then
        local md = profile.MonetizationData
        local vipBadge = panel:FindFirstChild("VIPBadge")
        if vipBadge then
            vipBadge.Visible = md.IsVIP == true
        end
    end
end

-- ─── Populate Stats Bar ───────────────────────────────────────────────────────
local function populateStats(profile: { [string]: any })
    local hud   = getHUD()
    if not hud  then return end
    local bar   = hud:FindFirstChild("StatsBar")
    if not bar  then return end

    local function setStat(id, val)
        local statFrame = bar:FindFirstChild(id .. "Stat")
        if not statFrame then return end
        local valLabel = statFrame:FindFirstChild("StatValue") :: TextLabel?
        if valLabel then valLabel.Text = val end
    end

    setStat("Coins", MathUtil.formatNumber(profile.Coins or 0))
    setStat("Wins",  (profile.Wins  or 0) .. " Wins")
    setStat("Rank",  profile.Rank or "Rookie")
end

-- ─── Wire Buttons ─────────────────────────────────────────────────────────────
local function wireButtons()
    local hud   = getHUD()
    if not hud  then return end

    -- Profile Panel Click -> Inspect self profile
    local profilePanel = hud:FindFirstChild("ProfilePanel")
    if profilePanel then
        profilePanel.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                SignalBus:Fire(Enums.Signal.OpenProfileCard)
            end
        end)
    end

    local tray  = hud:FindFirstChild("ButtonTray")
    if not tray then return end

    -- Play button → toggle ModeSelectPanel
    local playBtn = tray:FindFirstChild("PlayBtn") :: TextButton?
    if playBtn then
        playBtn.Activated:Connect(function()
            local modeSg = GUI:FindFirstChild("ModeSelectPanel") :: ScreenGui?
            if modeSg then
                modeSg.Enabled = not modeSg.Enabled
            else
                SignalBus:Fire(Enums.Signal.UIToggle, Enums.Panel.Queue, true)
            end
        end)
    end

    -- Wire ModeSelectPanel buttons
    task.delay(1, function()
        local modeSg = GUI:FindFirstChild("ModeSelectPanel") :: ScreenGui?
        if not modeSg then return end
        local bg = modeSg:FindFirstChild("BG")
        if not bg then return end

        local closeBtn = bg:FindFirstChild("CloseBtn") :: TextButton?
        if closeBtn then
            closeBtn.Activated:Connect(function()
                modeSg.Enabled = false
            end)
        end

        local rankedBtn = bg:FindFirstChild("Mode_Ranked") :: TextButton?
        if rankedBtn then
            rankedBtn.Activated:Connect(function()
                modeSg.Enabled = false
                local NetworkManager = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))
                NetworkManager.fireServer(Enums.RemoteEvent.JoinQueue, "Ranked")
            end)
        end

        local team2Btn = bg:FindFirstChild("Mode_Team2v2") :: TextButton?
        if team2Btn then
            team2Btn.Activated:Connect(function()
                modeSg.Enabled = false
                local NetworkManager = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))
                NetworkManager.fireServer(Enums.RemoteEvent.JoinQueue, "Team2v2")
            end)
        end

        local team3Btn = bg:FindFirstChild("Mode_Team3v3") :: TextButton?
        if team3Btn then
            team3Btn.Activated:Connect(function()
                modeSg.Enabled = false
                local NetworkManager = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))
                NetworkManager.fireServer(Enums.RemoteEvent.JoinQueue, "Team3v3")
            end)
        end

        local practiceBtn = bg:FindFirstChild("Mode_Practice") :: TextButton?
        if practiceBtn then
            practiceBtn.Activated:Connect(function()
                modeSg.Enabled = false
                local NetworkManager = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))
                NetworkManager.fireServer(Enums.RemoteEvent.InteractObject, "PracticeEntrance")
            end)
        end
    end)

    -- Premium Shop button (Phase 6)
    local premShopBtn = tray:FindFirstChild("PremiumShopBtn") :: TextButton?
    if premShopBtn then
        premShopBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenRobuxShopUI)
        end)
    end

    -- Shop button
    local shopBtn = tray:FindFirstChild("ShopBtn") :: TextButton?
    if shopBtn then
        shopBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenShopUI)
        end)
    end

    -- Inventory button
    local invBtn = tray:FindFirstChild("InventoryBtn") :: TextButton?
    if invBtn then
        invBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenInventoryUI)
        end)
    end

    -- Missions button
    local misBtn = tray:FindFirstChild("MissionsBtn") :: TextButton?
    if misBtn then
        misBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenMissionsUI)
        end)
    end

    -- Achievements button
    local achBtn = tray:FindFirstChild("AchievementsBtn") :: TextButton?
    if achBtn then
        achBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenAchievementsUI)
        end)
    end

    -- Shop button
    local shopBtn = tray:FindFirstChild("ShopBtn") :: TextButton?
    if shopBtn then
        shopBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenShopUI)
        end)
    end

    -- Lucky Spin button
    local spinBtn = tray:FindFirstChild("LuckySpinBtn") :: TextButton?
    if spinBtn then
        spinBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenLuckySpinUI)
        end)
    end

    -- Daily Reward button
    local dailyBtn = tray:FindFirstChild("DailyBtn") :: TextButton?
    if dailyBtn then
        dailyBtn.Activated:Connect(function()
            SignalBus:Fire(Enums.Signal.OpenDailyRewardUI)
        end)
    end

    -- Leaderboard button
    local lbBtn = tray:FindFirstChild("LeaderboardBtn") :: TextButton?
    if lbBtn then
        lbBtn.Activated:Connect(function()
            local lbGui = GUI:FindFirstChild("LeaderboardPanel") :: ScreenGui?
            if lbGui then
                lbGui.Enabled = not lbGui.Enabled
            end
        end)
    end

    -- Tab key → toggle entire HUD
    SignalBus:Connect("Input_ToggleHUD", function()
        hud.Enabled = not hud.Enabled
    end)
end

-- ─── Animate HUD In ───────────────────────────────────────────────────────────
local function animateIn()
    local hud = getHUD()
    if not hud then return end

    -- Fade-in after camera intro completes
    local function doAnimateIn()
        local profile = hud:FindFirstChild("ProfilePanel")
        local stats   = hud:FindFirstChild("StatsBar")
        local tray    = hud:FindFirstChild("ButtonTray")
        for _, panel in ipairs({ profile, stats, tray }) do
            if panel then
                if panel:IsA("CanvasGroup") then
                    panel.GroupTransparency = 1
                    TweenUtil.play(panel, "Fade", { GroupTransparency = 0 })
                else
                    panel.BackgroundTransparency = 1
                    TweenUtil.play(panel, "Fade", { BackgroundTransparency = 0 })
                end
            end
        end
    end

    -- Wait for camera intro signal
    SignalBus:Once(Enums.Signal.CameraIntroComplete, function()
        task.wait(0.3)
        doAnimateIn()
    end)
end

-- ─── Phase 6: VIP Badge & Boost Indicator ─────────────────────────────────────
-- Called when VIPStatusUpdate fires from the server after gamepass detection.
local function updateVIPBadge(vipData: table)
    local hud = getHUD()
    if not hud then return end

    local panel = hud:FindFirstChild("ProfilePanel")
    if not panel then return end

    -- Show/hide VIP badge
    local vipBadge = panel:FindFirstChild("VIPBadge")
    if vipBadge then
        vipBadge.Visible = vipData.IsVIP == true
        if vipData.IsVIP then
            -- Shift LevelBadge left to make room for VIPBadge
            local lvlBadge = panel:FindFirstChild("LevelBadge")
            if lvlBadge then
                lvlBadge.Position = UDim2.new(0.28, 0, 0.55, 0)
                lvlBadge.Size = UDim2.new(0, 55, 0, 22)
            end
            vipBadge.Position = UDim2.new(0.28, 60, 0.55, 0)
        end
    end

    -- Show coin boost indicator in StatsBar
    local bar = hud:FindFirstChild("StatsBar")
    if bar then
        local coinStat = bar:FindFirstChild("CoinsStat")
        if coinStat then
            local icon = coinStat:FindFirstChild("StatIcon")
            if icon and icon:IsA("TextLabel") then
                icon.Text = vipData.HasCoinBoost and "🔥🪙" or "🪙"
            end
        end
    end
end

-- ─── Public API ──────────────────────────────────────────────────────────────────────
function HUDController.init()
    local Remotes  = ReplicatedStorage:WaitForChild("Remotes", 15)
    local fnFolder = Remotes:WaitForChild("Functions", 10)
    local getProfileRF = fnFolder:WaitForChild(Enums.RemoteFunction.GetPlayerProfile, 10) :: RemoteFunction

    -- Fetch profile from server
    task.spawn(function()
        local ok, profile = pcall(function()
            return getProfileRF:InvokeServer()
        end)
        if ok and profile then
            populateProfile(profile)
            populateStats(profile)
        end
    end)

    -- Real-time Profile Updates
    SignalBus:Connect(Enums.Signal.ProfileDataUpdated, function(profile: table)
        populateProfile(profile)
        populateStats(profile)
    end)

    wireButtons()
    animateIn()

    -- Phase 6: Listen for VIP status changes from the server
    local eventsFolder = ReplicatedStorage:WaitForChild("Remotes", 15):WaitForChild("Events", 10)
    local vipRE = eventsFolder:FindFirstChild(Enums.RemoteEvent.VIPStatusUpdate) :: RemoteEvent?
    if vipRE then
        vipRE.OnClientEvent:Connect(function(data: table)
            if type(data) == "table" then
                updateVIPBadge(data)
            end
        end)
    end

    print("[HUDController] Initialised (Phase 6: VIP badge + boost indicator active).")
end

return HUDController

]====]
return "Synced HUDController"
