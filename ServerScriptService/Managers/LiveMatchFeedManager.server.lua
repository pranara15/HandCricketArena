--[[
    LiveMatchFeedManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 2B + Phase 7: Live Stadium LED Scoreboard & Match Feed Manager.

    WHY THIS MODULE EXISTS:
      Receives live match data (player names, current score, overs, status)
      and broadcasts updates to all lobby clients, updating the physical
      SurfaceGui stadium screens in the Workspace.

    PHASE 7 ADDITIONS:
      • IsPrivate flag: private matches are NOT shown on lobby screens
        or broadcast to clients who aren't participants or spectators
      • IsLive badge data: signals to client UI which matches are actively live
      • MatchType + RankLabel: surface Ranked tier info on lobby screens
      • getAllPublicFeeds(): used by client HUD to list spectatable matches

    HOW IT CONNECTS:
      MatchManager ──(pushes)──> LiveMatchFeedManager (this file)
                                    ├─ fires MatchFeedUpdate → Clients (public only)
                                    └─ updates Workspace stadium screens

    Location in Studio: ServerScriptService > Managers > LiveMatchFeedManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local Players           = game:GetService("Players")

local Shared    = ReplicatedStorage:WaitForChild("Shared")
local Enums     = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

-- ─── Remotes ──────────────────────────────────────────────────────────────────
local function getEvent(name: string): RemoteEvent
    local remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 20)
    local events = remotes:FindFirstChild("Events") or remotes:WaitForChild("Events", 10)
    local ev = events:FindFirstChild(name)
    if not ev then
        ev = events:WaitForChild(name, 3)
    end
    if not ev then
        ev = Instance.new("RemoteEvent")
        ev.Name = name
        ev.Parent = events
    end
    return ev :: RemoteEvent
end

local matchFeedRE = getEvent(Enums.RemoteEvent.MatchFeedUpdate or "MatchFeedUpdate")

-- Active match feed storage: _activeFeeds[matchId] = MatchFeedEntry
local _activeFeeds: { [string]: table } = {}

-- ─── Helper Functions ─────────────────────────────────────────────────────────

local function formatMatchTypeLabel(queueType: string, rankLabel: string?): string
    if queueType == "Ranked" then
        return "🏆 RANKED 1v1" .. (rankLabel and (" · " .. rankLabel) or "")
    elseif queueType == "Team2v2" then
        return "🔥 TEAM 2v2"
    elseif queueType == "Team3v3" then
        return "⚡ TEAM 3v3"
    elseif queueType == "Practice" then
        return "🎯 PRACTICE"
    else
        return "📺 LIVE MATCH"
    end
end

local function updateStadiumScreenModels(feedEntry: table)
    -- Only public matches appear on stadium screens
    if feedEntry.IsPrivate then return end

    local lobby = Workspace:FindFirstChild("Lobby")
    if not lobby then return end

    local modeLabel = formatMatchTypeLabel(feedEntry.QueueType or "Casual", feedEntry.RankLabel)

    for _, child in ipairs(lobby:GetChildren()) do
        if child.Name:find("MatchScreen") or child:FindFirstChild("ScoreSurfaceGui") then
            local gui = child:FindFirstChildOfClass("SurfaceGui")
            if gui then
                local titleLabel  = gui:FindFirstChild("TitleLabel")  :: TextLabel?
                local teamsLabel  = gui:FindFirstChild("TeamsLabel")  :: TextLabel?
                local scoreLabel  = gui:FindFirstChild("ScoreLabel")  :: TextLabel?
                local oversLabel  = gui:FindFirstChild("OversLabel")  :: TextLabel?
                local statusLabel = gui:FindFirstChild("StatusLabel") :: TextLabel?
                local liveBadge   = gui:FindFirstChild("LiveBadge")   :: TextLabel?

                if titleLabel  then titleLabel.Text  = modeLabel end
                if teamsLabel  then teamsLabel.Text  = (feedEntry.Player1Name or "P1") .. "  VS  " .. (feedEntry.Player2Name or "P2") end
                if scoreLabel  then scoreLabel.Text  = ("%d  —  %d"):format(feedEntry.Score1 or 0, feedEntry.Score2 or 0) end
                if oversLabel  then oversLabel.Text  = "Overs: " .. (feedEntry.Overs or "0.0") end
                if statusLabel then statusLabel.Text = feedEntry.Status or "In Progress" end
                if liveBadge   then
                    liveBadge.Text    = "● LIVE"
                    liveBadge.Visible = feedEntry.IsLive ~= false
                end
            end
        end
    end
end

-- Build a public-safe summary list for spectatable match browsing
local function buildPublicFeedList(): table
    local result = {}
    for matchId, entry in pairs(_activeFeeds) do
        if not entry.IsPrivate and entry.IsLive ~= false then
            table.insert(result, {
                MatchId     = matchId,
                Player1Name = entry.Player1Name,
                Player2Name = entry.Player2Name,
                Score1      = entry.Score1,
                Score2      = entry.Score2,
                Overs       = entry.Overs,
                Status      = entry.Status,
                QueueType   = entry.QueueType,
                RankLabel   = entry.RankLabel,
                SpectatorCount = entry.SpectatorCount or 0,
            })
        end
    end
    return result
end

-- ─── Public API ───────────────────────────────────────────────────────────────
local LiveMatchFeedManager = {}

--- Push/update feed for an active match.
---@param matchId string
---@param data table  May include: Player1Name, Player2Name, Score1, Score2, Overs, Status,
---                                QueueType, RankLabel, IsPrivate, IsLive, SpectatorCount
function LiveMatchFeedManager.updateFeed(matchId: string, data: table)
    local existing = _activeFeeds[matchId] or {
        MatchId     = matchId,
        Player1Name = "Player 1",
        Player2Name = "Player 2",
        Score1      = 0,
        Score2      = 0,
        Overs       = "0.0 / 6.0",
        Status      = "In Progress",
        QueueType   = "Casual",
        RankLabel   = nil,
        IsPrivate   = false,   -- Phase 7: private flag
        IsLive      = true,    -- Phase 7: live badge
        SpectatorCount = 0,    -- Phase 7: spectator count for display
    }

    for k, v in pairs(data) do
        existing[k] = v
    end

    _activeFeeds[matchId] = existing

    -- Update physical stadium screens for public matches only
    updateStadiumScreenModels(existing)

    -- Broadcast to all clients; clients filter IsPrivate on their end
    -- (server already guards: private match data only goes to participants via MatchStateSync)
    if not existing.IsPrivate then
        matchFeedRE:FireAllClients({
            MatchId        = existing.MatchId,
            Player1Name    = existing.Player1Name,
            Player2Name    = existing.Player2Name,
            Score1         = existing.Score1,
            Score2         = existing.Score2,
            Overs          = existing.Overs,
            Status         = existing.Status,
            QueueType      = existing.QueueType,
            RankLabel      = existing.RankLabel,
            IsLive         = existing.IsLive,
            SpectatorCount = existing.SpectatorCount,
        })
    end

    SignalBus:Fire(Enums.Signal.MatchFeedUpdated, existing)
end

--- Get feed entry for a match (returns nil for private matches when requested externally).
---@param matchId string
---@param includePrivate boolean?  Only pass true from server-internal callers
---@return table?
function LiveMatchFeedManager.getFeed(matchId: string, includePrivate: boolean?): table?
    local entry = _activeFeeds[matchId]
    if not entry then return nil end
    if entry.IsPrivate and not includePrivate then return nil end
    return entry
end

--- Get all public, live match feeds (used by client spectator browser).
---@return table
function LiveMatchFeedManager.getAllPublicFeeds(): table
    return buildPublicFeedList()
end

--- Update spectator count on a live feed entry.
---@param matchId string
---@param count number
function LiveMatchFeedManager.updateSpectatorCount(matchId: string, count: number)
    local entry = _activeFeeds[matchId]
    if entry then
        entry.SpectatorCount = count
    end
end

--- Clear feed when match completes.
---@param matchId string
function LiveMatchFeedManager.clearFeed(matchId: string)
    local entry = _activeFeeds[matchId]
    if entry then
        -- Send a final "ended" broadcast so clients remove it from spectate list
        if not entry.IsPrivate then
            matchFeedRE:FireAllClients({
                MatchId  = matchId,
                Status   = "Ended",
                IsLive   = false,
            })
        end
    end
    _activeFeeds[matchId] = nil
end

-- Sync all public feeds to new players entering server
Players.PlayerAdded:Connect(function(player: Player)
    task.delay(5, function()
        if not player.Parent then return end
        for _, feedEntry in pairs(_activeFeeds) do
            if not feedEntry.IsPrivate then
                matchFeedRE:FireClient(player, {
                    MatchId        = feedEntry.MatchId,
                    Player1Name    = feedEntry.Player1Name,
                    Player2Name    = feedEntry.Player2Name,
                    Score1         = feedEntry.Score1,
                    Score2         = feedEntry.Score2,
                    Overs          = feedEntry.Overs,
                    Status         = feedEntry.Status,
                    QueueType      = feedEntry.QueueType,
                    RankLabel      = feedEntry.RankLabel,
                    IsLive         = feedEntry.IsLive,
                    SpectatorCount = feedEntry.SpectatorCount,
                })
            end
        end
    end)
end)

-- ─── Self Register ───────────────────────────────────────────────────────────
_G.LiveMatchFeedManager = LiveMatchFeedManager

print("[LiveMatchFeedManager] Online. Stadium LED scoreboard feed active (Phase 7).")
