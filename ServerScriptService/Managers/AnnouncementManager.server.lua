--[[
    AnnouncementManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 7: Server-Controlled Community Announcement System.

    WHY THIS MODULE EXISTS:
      Broadcasts configurable community announcements to all players
      in the lobby on a timed, non-spammy schedule. Announcements are
      defined in GameConfig.ANNOUNCEMENTS and can be toggled per-entry.

    SECURITY:
      • Announcements are ONLY sent from server (this file)
      • Clients cannot trigger announcements via remotes
      • Uses the existing NotificationPush RemoteEvent

    HOW IT CONNECTS:
      AnnouncementManager ──> NotificationPush RemoteEvent → All clients
                         ──> AnnouncementBroadcast RemoteEvent → All clients (for ticker)

    Location in Studio: ServerScriptService > Managers > AnnouncementManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local CFG = GameConfig.ANNOUNCEMENTS or {
    MIN_INTERVAL = 120,
    MESSAGES     = {},
}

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

local announcementRE = getEvent(Enums.RemoteEvent.AnnouncementBroadcast or "AnnouncementBroadcast")
local notifyRE       = getEvent(Enums.RemoteEvent.NotificationPush or "NotificationPush")

-- ─── State ────────────────────────────────────────────────────────────────────
local _messageIndex  = 0
local _lastSentTime  = 0

-- Build active message list (only Enabled = true entries)
local function getEnabledMessages(): table
    local enabled = {}
    for _, msg in ipairs(CFG.MESSAGES or {}) do
        if msg.Enabled ~= false then
            table.insert(enabled, msg)
        end
    end
    return enabled
end

-- ─── Public API ───────────────────────────────────────────────────────────────
local AnnouncementManager = {}

--- Broadcast a specific announcement to all players immediately.
--- Used for system-triggered announcements (e.g. event start).
---@param text string
---@param icon string?
function AnnouncementManager.broadcast(text: string, icon: string?)
    local now = os.clock()
    if now - _lastSentTime < (CFG.MIN_INTERVAL or 120) then
        -- Rate limit: skip if too soon
        return
    end
    _lastSentTime = now

    local payload = {
        Text = text,
        Icon = icon or "📢",
    }

    -- Fire the dedicated announcement event (for ticker display)
    announcementRE:FireAllClients(payload)

    -- Also fire as a subtle notification
    notifyRE:FireAllClients({
        Title = "📢 Announcement",
        Body  = text,
        Icon  = icon or "📢",
        Color = Color3.fromRGB(255, 180, 50),
    })

    SignalBus:Fire(Enums.Signal.AnnouncementBroadcast, text)
    print(("[AnnouncementManager] Broadcast: %s"):format(text))
end

--- Send a welcome announcement to a newly joined player.
---@param player Player
function AnnouncementManager.sendWelcome(player: Player)
    task.delay(8, function()
        if not player.Parent then return end
        announcementRE:FireClient(player, {
            Text = "🏏 Welcome to Hand Cricket Arena! Join a Club and compete in Events!",
            Icon = "🏏",
        })
    end)
end

-- ─── Broadcast Loop ───────────────────────────────────────────────────────────

task.spawn(function()
    -- Initial delay so players can load in before first announcement
    task.wait(30)

    while true do
        local enabled = getEnabledMessages()
        if #enabled > 0 then
            _messageIndex = (_messageIndex % #enabled) + 1
            local msg = enabled[_messageIndex]
            if msg then
                AnnouncementManager.broadcast(msg.Text, "📢")
            end
        end
        task.wait(math.max(CFG.MIN_INTERVAL or 120, 120))
    end
end)

-- ─── Player Welcome ───────────────────────────────────────────────────────────

Players.PlayerAdded:Connect(function(player: Player)
    AnnouncementManager.sendWelcome(player)
end)

-- ─── Self Register ───────────────────────────────────────────────────────────
_G.AnnouncementManager = AnnouncementManager

print("[AnnouncementManager] Online. Community announcement system ready.")
