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

    -- Tab key → toggle entire HUD

    -- Tab key → toggle entire HUD
    SignalBus:Connect("Input_ToggleHUD", function()
        hud.Enabled = not hud.Enabled
    end)
end

-- ─── Animate HUD In ───────────────────────────────────────────────────────────
local function animateIn()
    local hud = getHUD()
    if not hud then return end

    -- Reveal HUD after camera intro movements conclude
    SignalBus:Once(Enums.Signal.CameraIntroComplete, function()
        hud.Enabled = true

        local socialHUD = GUI:FindFirstChild("SocialHUD") :: ScreenGui?
        if socialHUD then
            socialHUD.Enabled = true
        end

        local profile = hud:FindFirstChild("ProfilePanel")
        local stats   = hud:FindFirstChild("StatsBar")
        local tray    = hud:FindFirstChild("ButtonTray")

        if profile then
            profile.Position = UDim2.new(0, 12, 0, -50)
            TweenUtil.play(profile, "Spring", { Position = UDim2.new(0, 12, 0, 8) }, 0.45)
        end
        if stats then
            stats.Position = UDim2.new(0.5, -160, 0, -50)
            TweenUtil.play(stats, "Spring", { Position = UDim2.new(0.5, -160, 0, 8) }, 0.45)
        end
        if tray then
            local origPos = tray.Position
            tray.Position = origPos + UDim2.new(0, 50, 0, 0)
            TweenUtil.play(tray, "Spring", { Position = origPos }, 0.45)
        end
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
                icon.Text = vipData.HasCoinBoost and "🔥💰" or "💰"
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
