--[[
    RankedUIController.lua
    ══════════════════════════════════════════════════════════════════
    Phase 5: Client-Side Ranked HUD, Rank Badge, and Rank Update Popup.

    WHY THIS MODULE EXISTS:
      Displays the player's current rank tier and MMR in the Lobby HUD.
      Shows an animated rank update popup (RANK UP! / RANK DOWN!) after
      each Ranked 1v1 match. Manages the Season Info panel.

    HOW IT CONNECTS:
      Server fires RankUpdate → RankedUIController shows popup
      Server fires SeasonData → RankedUIController updates season panel
      ProfileUpdated → RankedUIController updates rank badge in HUD

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > RankedUIController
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

local RankedUIController = {}

-- ─── Rank Tier Config (mirrors server GameConfig.RANK_TIERS) ─────────────────
local DEFAULT_RANK_TIERS = {
    { Tier = "Bronze",   MinMMR = 0,    MaxMMR = 1099, Color = Color3.fromRGB(180, 120, 60),  Icon = "🟤" },
    { Tier = "Silver",   MinMMR = 1100, MaxMMR = 1299, Color = Color3.fromRGB(192, 192, 192), Icon = "⚪" },
    { Tier = "Gold",     MinMMR = 1300, MaxMMR = 1599, Color = Color3.fromRGB(255, 215, 0),   Icon = "🟡" },
    { Tier = "Platinum", MinMMR = 1600, MaxMMR = 1899, Color = Color3.fromRGB(78, 205, 196),  Icon = "💎" },
    { Tier = "Diamond",  MinMMR = 1900, MaxMMR = 2199, Color = Color3.fromRGB(155, 89, 182),  Icon = "🔮" },
    { Tier = "Master",   MinMMR = 2200, MaxMMR = 2499, Color = Color3.fromRGB(231, 76, 60),   Icon = "🔥" },
    { Tier = "Champion", MinMMR = 2500, MaxMMR = math.huge, Color = Color3.fromRGB(241, 196, 15), Icon = "👑" },
}

local RANK_TIERS = (GameConfig and GameConfig.RANK_TIERS) or DEFAULT_RANK_TIERS

local function getRankConfig(tier: string?): table
    local targetTier = tier or "Bronze"
    local tiers = (GameConfig and GameConfig.RANK_TIERS) or DEFAULT_RANK_TIERS
    for _, t in ipairs(tiers) do
        if t and t.Tier == targetTier then return t end
    end
    return { Tier = "Bronze", Icon = "🟤", Color = Color3.fromRGB(180, 120, 60) }
end

-- ─── HUD Rank Badge Update ────────────────────────────────────────────────────

--- Update the rank badge in the Lobby HUD StatsBar.
---@param rankTier string
---@param mmr number
local function updateHUDRankBadge(rankTier: string?, mmr: number?)
    local hud = GUI:FindFirstChild("LobbyHUD") :: ScreenGui?
    if not hud then return end

    local statsBar = hud:FindFirstChild("StatsBar") :: Frame?
    if not statsBar then return end

    local rankStat = statsBar:FindFirstChild("RankStat") :: Frame?
    if not rankStat then return end

    local iconLabel = rankStat:FindFirstChild("StatIcon") :: TextLabel?
    local valueLabel = rankStat:FindFirstChild("StatValue") :: TextLabel?

    local rc = getRankConfig(rankTier)

    if iconLabel then iconLabel.Text = rc.Icon end
    if valueLabel then
        valueLabel.Text = rankTier or "Bronze"
        valueLabel.TextColor3 = rc.Color
    end
end

-- ─── Rank Update Popup ────────────────────────────────────────────────────────

--- Display the rank update popup (MMR change + optional rank change).
---@param data table { IsWinner, OldMMR, NewMMR, MMRChange, OldRank, NewRank, Promotion, IsPlacement }
local function showRankUpdatePopup(data: table?)
    if not data or type(data) ~= "table" then return end
    local sg = GUI:FindFirstChild("RankUpdatePanel") :: ScreenGui?
    if not sg then return end
    sg.Enabled = true

    local bg = sg:FindFirstChild("BG") :: Frame?
    if not bg then return end

    local promoted  = data.Promotion == "RANK UP!"
    local demoted   = data.Promotion == "RANK DOWN!"
    local rankChanged = promoted or demoted

    -- Determine accent color
    local accentColor = data.IsWinner and Color3.fromRGB(52, 200, 90) or Color3.fromRGB(220, 60, 60)
    if rankChanged then
        accentColor = promoted and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(200, 80, 80)
    end

    -- Stroke update
    local stroke = bg:FindFirstChildWhichIsA("UIStroke")
    if stroke then stroke.Color = accentColor end

    -- Result label
    local resultLabel = bg:FindFirstChild("ResultLabel") :: TextLabel?
    if resultLabel then
        if rankChanged then
            resultLabel.Text = data.Promotion or "RANK UPDATE"
        elseif data.IsWinner then
            resultLabel.Text = "✓ VICTORY"
        else
            resultLabel.Text = "✗ DEFEAT"
        end
        resultLabel.TextColor3 = accentColor
    end

    -- MMR change
    local mmrLabel = bg:FindFirstChild("MMRChange") :: TextLabel?
    if mmrLabel then
        local mmrChange = data.MMRChange or 0
        local sign = mmrChange >= 0 and "+" or ""
        mmrLabel.Text = ("%s%d MMR"):format(sign, mmrChange)
        mmrLabel.TextColor3 = mmrChange >= 0
            and Color3.fromRGB(52, 200, 90)
            or Color3.fromRGB(220, 60, 60)
    end

    -- New MMR total
    local newMMRLabel = bg:FindFirstChild("NewMMRLabel") :: TextLabel?
    if newMMRLabel then
        newMMRLabel.Text = ("Total MMR: %d"):format(data.NewMMR or 1000)
    end

    -- Rank change display
    local rankChangeFrame = bg:FindFirstChild("RankChangeFrame") :: Frame?
    if rankChangeFrame then
        rankChangeFrame.Visible = rankChanged
        if rankChanged then
            local oldRankLabel = rankChangeFrame:FindFirstChild("OldRank") :: TextLabel?
            local arrowLabel   = rankChangeFrame:FindFirstChild("Arrow")   :: TextLabel?
            local newRankLabel = rankChangeFrame:FindFirstChild("NewRank") :: TextLabel?

            if oldRankLabel then
                local oldRc = getRankConfig(data.OldRank or "Bronze")
                oldRankLabel.Text = oldRc.Icon .. " " .. (data.OldRank or "Bronze")
                oldRankLabel.TextColor3 = oldRc.Color
            end
            if arrowLabel then
                arrowLabel.Text = promoted and "→" or "↓"
                arrowLabel.TextColor3 = promoted and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(200, 80, 80)
            end
            if newRankLabel then
                local newRc = getRankConfig(data.NewRank or "Bronze")
                newRankLabel.Text = newRc.Icon .. " " .. (data.NewRank or "Bronze")
                newRankLabel.TextColor3 = newRc.Color
            end
        end
    end

    -- Placement info
    local placementLabel = bg:FindFirstChild("PlacementLabel") :: TextLabel?
    if placementLabel then
        placementLabel.Visible = data.IsPlacement == true
        if data.IsPlacement then
            placementLabel.Text = "Placement Match"
        end
    end

    -- Play sound
    local audio = GameConfig and GameConfig.AUDIO
    if rankChanged and audio then
        local sndId = promoted and audio.RankUp or audio.RankDown
        if sndId and sndId.Id ~= "" then
            SoundUtil.create(GUI, sndId, "SFX_RankChange"):Play()
        end
    end

    -- Pop animation
    bg.GroupTransparency = 1
    bg.Size = UDim2.new(0, 380, 0, 280)
    TweenUtil.play(bg, "Elastic", {
        GroupTransparency = 0,
        Size = UDim2.new(0, 420, 0, 320),
    })

    -- Wire close button
    local closeBtn = bg:FindFirstChild("CloseBtn") :: TextButton?
    if closeBtn then
        local conn
        conn = closeBtn.Activated:Connect(function()
            conn:Disconnect()
            if bg:IsA("CanvasGroup") then
                TweenUtil.play(bg, "Smooth", { GroupTransparency = 1 })
            end
            task.delay(0.3, function() sg.Enabled = false end)
        end)
    end

    -- Auto close after 8 seconds
    task.delay(8, function()
        if sg.Enabled then
            sg.Enabled = false
        end
    end)

    -- Update rank badge after result
    if data.NewRank then
        updateHUDRankBadge(data.NewRank, data.NewMMR)
    end
end

-- ─── Season Panel ─────────────────────────────────────────────────────────────

local function updateSeasonPanel(data: table?)
    if not data or type(data) ~= "table" then return end
    local sg = GUI:FindFirstChild("SeasonPanel") :: ScreenGui?
    if not sg then return end

    local bg = sg:FindFirstChild("BG") :: Frame?
    if not bg then return end

    local function updateLabel(name: string, text: string)
        local l = bg:FindFirstChild(name) :: TextLabel?
        if l then l.Text = text end
    end

    updateLabel("SeasonIdLabel",   "Season: " .. tostring(data.SeasonId or "S1"))
    updateLabel("SeasonMMRLabel",  "Season MMR: " .. tostring(data.PlayerSeasonMMR or 1000))
    updateLabel("SeasonWLLabel",   ("W: %d  L: %d"):format(data.PlayerSeasonWins or 0, data.PlayerSeasonLosses or 0))
    updateLabel("PeakRankLabel",   "Peak: " .. tostring(data.PlayerSeasonPeakRank or "Bronze"))

    local rc = getRankConfig(data.PlayerSeasonPeakRank or "Bronze")
    updateLabel("PeakRankIcon", rc.Icon)
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function RankedUIController.init()
    -- Listen for RankUpdate from server (after ranked match)
    SignalBus:Connect((Enums and Enums.Signal and Enums.Signal.RankChanged) or "RankChanged", function(player, oldRank, newRank, promoted)
        -- This fires on server. On client we receive RankUpdate RemoteEvent via NetworkManager bridge.
    end)

    -- Listen for profile data updates to refresh rank badge
    SignalBus:Connect((Enums and Enums.Signal and Enums.Signal.ProfileDataUpdated) or "ProfileDataUpdated", function(profile: table)
        if profile and profile.RankedData then
            local rd = profile.RankedData
            updateHUDRankBadge(rd.RankTier or "Bronze", rd.MMR or 1000)
        end
    end)

    -- Wire RankUpdate remote event (bridged via NetworkManager)
    task.delay(1.5, function()
        local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
        if not Remotes then return end
        local Events  = Remotes:WaitForChild("Events", 10)
        if not Events then return end

        local rankREName = (Enums and Enums.RemoteEvent and Enums.RemoteEvent.RankUpdate) or "RankUpdate"
        if rankREName then
            local rankRE = Events:FindFirstChild(rankREName) or Events:WaitForChild(rankREName, 5) :: RemoteEvent?
            if rankRE then
                rankRE.OnClientEvent:Connect(function(data: table)
                    if data and type(data) == "table" then
                        showRankUpdatePopup(data)
                    end
                end)
            end
        end

        local seasonREName = (Enums and Enums.RemoteEvent and Enums.RemoteEvent.SeasonData) or "SeasonData"
        if seasonREName then
            local seasonRE = Events:FindFirstChild(seasonREName) or Events:WaitForChild(seasonREName, 5) :: RemoteEvent?
            if seasonRE then
                seasonRE.OnClientEvent:Connect(function(data: table)
                    if data and type(data) == "table" then
                        updateSeasonPanel(data)
                    end
                end)
            end
        end
    end)

    print("[RankedUIController] Initialized. Rank badge HUD and rank update popup ready.")
end

--- Force-update the rank badge (call after profile load).
---@param rankTier string
---@param mmr number
function RankedUIController.updateBadge(rankTier: string, mmr: number)
    updateHUDRankBadge(rankTier, mmr)
end

return RankedUIController
