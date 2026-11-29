--[[
    ClubManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 7: Server-Authoritative Club Management System.

    WHY THIS MODULE EXISTS:
      Manages the full club lifecycle: creation, membership, roles,
      invitations, XP progression, level-up rewards, and persistent
      storage in a dedicated DataStore (separate from player profiles).

    ARCHITECTURE:
      • All club data lives in HCA_Clubs_v1 DataStore (NOT player profiles)
      • Player profiles store only a ClubId reference string
      • In-memory cache: _clubs[clubId] = clubRecord
      • In-memory index: _playerClub[userId] = clubId
      • Periodic save every 5 min + BindToClose guard

    ROLES:
      Owner  — Disband, transfer ownership, all admin actions
      Admin  — Invite, kick non-admin, manage settings
      Member — Play, contribute XP, view club info

    SECURITY:
      • All permission checks are server-authoritative
      • Clients send action strings; server re-validates role before acting
      • Never trust payload.Role from client

    HOW IT CONNECTS:
      RemoteService (ClubAction) ──> ClubManager (this file)
                                          ├─ uses ProfileManager (reads ClubId field)
                                          ├─ uses RewardManager / InventoryManager (level rewards)
                                          ├─ fires GlobalLeaderboardManager.updateClubScore
                                          └─ fires NotificationPush to members

    Location in Studio: ServerScriptService > Managers > ClubManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local DataStoreService  = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))

local CFG = GameConfig.CLUBS or {}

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

local clubActionRE  = getEvent(Enums.RemoteEvent.ClubAction or "ClubAction")
local clubDataRE    = getEvent(Enums.RemoteEvent.ClubData or "ClubData")
local clubInviteRE  = getEvent(Enums.RemoteEvent.ClubInvite or "ClubInvite")
local notifyRE      = getEvent(Enums.RemoteEvent.NotificationPush or "NotificationPush")

-- ─── DataStore ────────────────────────────────────────────────────────────────
local _clubStore: DataStore? = nil
local _storeOk, _storeResult = pcall(function()
    return DataStoreService:GetDataStore(CFG.DATASTORE_NAME or "HCA_Clubs_v1")
end)
if _storeOk and _storeResult then
    _clubStore = _storeResult
    print("[ClubManager] Club DataStore ready:", CFG.DATASTORE_NAME or "HCA_Clubs_v1")
else
    warn("[ClubManager] Club DataStore unavailable — running in-memory mode only.")
end

-- ─── In-Memory State ──────────────────────────────────────────────────────────
-- _clubs[clubId] = { ClubId, ClubName, OwnerUserId, Members, Roles, Level, XP, ... }
local _clubs: { [string]: table }    = {}
-- _playerClub[userId] = clubId
local _playerClub: { [number]: string } = {}
-- _pendingInvites[userId] = { ClubId, FromUserId, Expire }
local _pendingInvites: { [number]: table } = {}
-- _dirtyClubs[clubId] = true — flagged for next save cycle
local _dirtyClubs: { [string]: boolean } = {}

-- ─── Helpers ──────────────────────────────────────────────────────────────────

local function generateClubId(): string
    return "C_" .. tostring(os.clock()):gsub("%.", "") .. "_" .. tostring(math.random(1000, 9999))
end

local function getKey(clubId: string): string
    return (CFG.DATASTORE_KEY_PREFIX or "Club_") .. clubId
end

local function saveClub(clubId: string)
    local club = _clubs[clubId]
    if not club or not _clubStore then return end
    local ok, err = pcall(function()
        _clubStore:SetAsync(getKey(clubId), club)
    end)
    if ok then
        _dirtyClubs[clubId] = nil
    else
        warn(("[ClubManager] Failed to save club %s: %s"):format(clubId, tostring(err)))
    end
end

local function markDirty(clubId: string)
    _dirtyClubs[clubId] = true
end

local function getPlayerRole(club: table, userId: number): string?
    if not club or not club.Roles then return nil end
    return club.Roles[tostring(userId)]
end

local function isOwner(club: table, userId: number): boolean
    return getPlayerRole(club, userId) == Enums.ClubRole.Owner
end

local function isAdminOrAbove(club: table, userId: number): boolean
    local role = getPlayerRole(club, userId)
    return role == Enums.ClubRole.Owner or role == Enums.ClubRole.Admin
end

local function isMember(club: table, userId: number): boolean
    return getPlayerRole(club, userId) ~= nil
end

-- Get current level record from config for a given XP total
local function getClubLevel(xp: number): number
    local levels = CFG.LEVELS or {}
    local level = 1
    for _, entry in ipairs(levels) do
        if xp >= entry.XPRequired then
            level = entry.Level
        else
            break
        end
    end
    return math.min(level, CFG.MAX_LEVEL or 10)
end

-- Build a safe serialisable member list (userId strings → display name)
local function buildMemberNames(club: table): { [string]: string }
    local names = {}
    for uidStr in pairs(club.Roles or {}) do
        local uid = tonumber(uidStr)
        if uid then
            local player = Players:GetPlayerByUserId(uid)
            names[uidStr] = player and player.DisplayName or ("User#" .. uidStr)
        end
    end
    return names
end

-- Notify all online club members
local function notifyClubMembers(club: table, data: table, exclude: Player?)
    for uidStr in pairs(club.Roles or {}) do
        local uid = tonumber(uidStr)
        if uid then
            local p = Players:GetPlayerByUserId(uid)
            if p and p ~= exclude then
                notifyRE:FireClient(p, data)
            end
        end
    end
end

-- Push club data to all online members (and optionally one extra player)
local function pushClubToMembers(clubId: string, extra: Player?)
    local club = _clubs[clubId]
    if not club then return end

    local payload = {
        ClubId      = club.ClubId,
        ClubName    = club.ClubName,
        OwnerUserId = club.OwnerUserId,
        Level       = club.Level,
        XP          = club.XP,
        Wins        = club.ClubWins,
        Matches     = club.ClubMatches,
        CreatedAt   = club.ClubCreatedAt,
        MemberCount = club.MemberCount,
        MemberNames = buildMemberNames(club),
        Roles       = club.Roles,
        SeasonId    = club.SeasonId,
        Description = club.Description or "",
        Badge       = club.Badge or "🏏",
    }

    for uidStr in pairs(club.Roles or {}) do
        local uid = tonumber(uidStr)
        if uid then
            local p = Players:GetPlayerByUserId(uid)
            if p then
                clubDataRE:FireClient(p, payload)
            end
        end
    end

    if extra then
        clubDataRE:FireClient(extra, payload)
    end
end

-- ─── DataStore Load ────────────────────────────────────────────────────────────

local function loadClub(clubId: string): table?
    if not _clubStore then return nil end
    local ok, data = pcall(function()
        return _clubStore:GetAsync(getKey(clubId))
    end)
    if ok and type(data) == "table" then
        return data
    end
    return nil
end

-- ─── Public API ───────────────────────────────────────────────────────────────
local ClubManager = {}

--- Validate a club name. Returns (valid, errorMessage)
---@param name string
---@return boolean, string?
function ClubManager.validateName(name: string): (boolean, string?)
    if type(name) ~= "string" then return false, "Name must be a string" end
    local trimmed = name:match("^%s*(.-)%s*$")
    if #trimmed < (CFG.NAME_MIN_LENGTH or 3) then
        return false, ("Club name must be at least %d characters"):format(CFG.NAME_MIN_LENGTH or 3)
    end
    if #trimmed > (CFG.NAME_MAX_LENGTH or 24) then
        return false, ("Club name must be at most %d characters"):format(CFG.NAME_MAX_LENGTH or 24)
    end
    if not trimmed:match(CFG.NAME_ALLOWED_PATTERN or "^[%w%s%-_]+$") then
        return false, "Club name contains invalid characters"
    end
    -- Check for duplicate names (case-insensitive)
    for _, club in pairs(_clubs) do
        if club.ClubName:lower() == trimmed:lower() then
            return false, "A club with that name already exists"
        end
    end
    return true, nil
end

--- Create a new club for a player.
---@param player Player
---@param name string
---@param badge string?   Emoji badge character
---@param description string?
---@return boolean, string?
function ClubManager.createClub(player: Player, name: string, badge: string?, description: string?): (boolean, string?)
    local userId = player.UserId

    -- Guard: already in a club
    if _playerClub[userId] then
        return false, "You are already in a club. Leave your current club first."
    end

    -- Validate name
    local valid, nameErr = ClubManager.validateName(name)
    if not valid then return false, nameErr end

    local clubId = generateClubId()
    local now    = os.time()

    local club = {
        ClubId        = clubId,
        ClubName      = name:match("^%s*(.-)%s*$"),
        OwnerUserId   = userId,
        Roles         = { [tostring(userId)] = Enums.ClubRole.Owner },
        Members       = { userId },  -- array of userIds (for ordered listing)
        MemberCount   = 1,
        Level         = 1,
        XP            = 0,
        ClubWins      = 0,
        ClubMatches   = 0,
        ClubCreatedAt = now,
        SeasonId      = (GameConfig.SEASONS and GameConfig.SEASONS.CURRENT_SEASON_ID) or "S1",
        Description   = description or "",
        Badge         = badge or "🏏",
        SeasonXP      = 0,
        SeasonWins    = 0,
    }

    _clubs[clubId]        = club
    _playerClub[userId]   = clubId
    markDirty(clubId)

    -- Update player profile with ClubId reference
    local pm = _G.ProfileManager
    if pm then
        local profile = pm.getProfile(player)
        if profile then
            profile.ClubId = clubId
            pm.pushProfileToClient(player)
        end
    end

    -- Push initial club data to creator
    pushClubToMembers(clubId, player)

    notifyRE:FireClient(player, {
        Title = "🏏 Club Created!",
        Body  = ("Your club '%s' is ready! Invite friends to join."):format(club.ClubName),
        Icon  = "🏏",
        Color = Color3.fromRGB(52, 200, 90),
    })

    SignalBus:Fire(Enums.Signal.ClubCreated, club)
    print(("[ClubManager] Club '%s' (%s) created by %s"):format(club.ClubName, clubId, player.Name))
    return true, clubId
end

--- Get club data by clubId (safe copy for remotes).
---@param clubId string
---@return table?
function ClubManager.getClubData(clubId: string): table?
    local club = _clubs[clubId]
    if not club then return nil end
    return {
        ClubId      = club.ClubId,
        ClubName    = club.ClubName,
        OwnerUserId = club.OwnerUserId,
        Level       = club.Level,
        XP          = club.XP,
        Wins        = club.ClubWins,
        Matches     = club.ClubMatches,
        MemberCount = club.MemberCount,
        MemberNames = buildMemberNames(club),
        Roles       = club.Roles,
        SeasonId    = club.SeasonId,
        Description = club.Description,
        Badge       = club.Badge,
        SeasonXP    = club.SeasonXP,
        SeasonWins  = club.SeasonWins,
    }
end

--- Get a player's club data.
---@param player Player
---@return table?
function ClubManager.getPlayerClubData(player: Player): table?
    local clubId = _playerClub[player.UserId]
    if not clubId then return nil end
    return ClubManager.getClubData(clubId)
end

--- Get the clubId a player belongs to.
---@param userId number
---@return string?
function ClubManager.getPlayerClubId(userId: number): string?
    return _playerClub[userId]
end

--- Send a club invitation to a target player.
---@param sender Player
---@param targetPlayer Player
---@return boolean, string?
function ClubManager.invitePlayer(sender: Player, targetPlayer: Player): (boolean, string?)
    if sender == targetPlayer then return false, "Cannot invite yourself" end
    if not targetPlayer.Parent then return false, "Player not found" end

    local senderClubId = _playerClub[sender.UserId]
    if not senderClubId then return false, "You are not in a club" end

    local club = _clubs[senderClubId]
    if not club then return false, "Club not found" end

    -- Permission: Owner or Admin can invite
    if not isAdminOrAbove(club, sender.UserId) then
        return false, "Only club Owners and Admins can send invites"
    end

    -- Max members check
    if club.MemberCount >= (CFG.MAX_MEMBERS or 30) then
        return false, "Club is full"
    end

    -- Target already in a club?
    if _playerClub[targetPlayer.UserId] then
        return false, targetPlayer.DisplayName .. " is already in a club"
    end

    -- Set or overwrite pending invite
    _pendingInvites[targetPlayer.UserId] = {
        ClubId     = senderClubId,
        FromUserId = sender.UserId,
        Expire     = os.clock() + (CFG.INVITE_TIMEOUT or 30),
    }

    -- Notify target
    clubInviteRE:FireClient(targetPlayer, {
        ClubId    = senderClubId,
        ClubName  = club.ClubName,
        ClubBadge = club.Badge,
        FromName  = sender.DisplayName,
    })
    notifyRE:FireClient(targetPlayer, {
        Title = "📨 Club Invite",
        Body  = sender.DisplayName .. " invited you to join '" .. club.ClubName .. "'",
        Icon  = "🏏",
        Color = Color3.fromRGB(80, 160, 255),
    })
    notifyRE:FireClient(sender, {
        Title = "Invite Sent",
        Body  = "Club invite sent to " .. targetPlayer.DisplayName,
        Icon  = "📨",
    })

    print(("[ClubManager] %s invited %s to club %s"):format(sender.Name, targetPlayer.Name, senderClubId))
    return true, nil
end

--- Accept a pending club invitation.
---@param player Player
---@return boolean, string?
function ClubManager.acceptInvite(player: Player): (boolean, string?)
    local userId = player.UserId
    local invite = _pendingInvites[userId]

    if not invite or os.clock() > invite.Expire then
        _pendingInvites[userId] = nil
        return false, "Invite has expired"
    end
    _pendingInvites[userId] = nil

    if _playerClub[userId] then
        return false, "You are already in a club"
    end

    local club = _clubs[invite.ClubId]
    if not club then return false, "Club no longer exists" end

    if club.MemberCount >= (CFG.MAX_MEMBERS or 30) then
        return false, "Club is now full"
    end

    -- Add member
    club.Roles[tostring(userId)] = Enums.ClubRole.Member
    table.insert(club.Members, userId)
    club.MemberCount = club.MemberCount + 1
    _playerClub[userId] = invite.ClubId
    markDirty(invite.ClubId)

    -- Update player profile ClubId
    local pm = _G.ProfileManager
    if pm then
        local profile = pm.getProfile(player)
        if profile then
            profile.ClubId = invite.ClubId
            pm.pushProfileToClient(player)
        end
    end

    -- Notify all members
    notifyClubMembers(club, {
        Title = "🏏 New Member!",
        Body  = player.DisplayName .. " joined the club!",
        Icon  = "🏏",
        Color = Color3.fromRGB(52, 200, 90),
    })

    pushClubToMembers(invite.ClubId)

    SignalBus:Fire(Enums.Signal.ClubMemberJoined, club, player)
    print(("[ClubManager] %s joined club '%s'"):format(player.Name, club.ClubName))
    return true, nil
end

--- Reject a pending invitation.
---@param player Player
function ClubManager.rejectInvite(player: Player)
    local invite = _pendingInvites[player.UserId]
    if invite then
        local club = _clubs[invite.ClubId]
        -- Optionally notify the inviter
        if club then
            local inviter = Players:GetPlayerByUserId(invite.FromUserId)
            if inviter then
                notifyRE:FireClient(inviter, {
                    Title = "Invite Declined",
                    Body  = player.DisplayName .. " declined your club invite.",
                    Icon  = "❌",
                })
            end
        end
        _pendingInvites[player.UserId] = nil
    end
end

--- Leave a club.
---@param player Player
---@return boolean, string?
function ClubManager.leaveClub(player: Player): (boolean, string?)
    local userId  = player.UserId
    local clubId  = _playerClub[userId]
    if not clubId then return false, "You are not in a club" end

    local club = _clubs[clubId]
    if not club then
        _playerClub[userId] = nil
        return false, "Club not found"
    end

    -- Owner must transfer or disband before leaving
    if club.OwnerUserId == userId then
        return false, "You are the owner. Transfer ownership or disband the club first."
    end

    -- Remove member
    club.Roles[tostring(userId)] = nil
    for i, uid in ipairs(club.Members) do
        if uid == userId then table.remove(club.Members, i) break end
    end
    club.MemberCount = math.max(0, club.MemberCount - 1)
    _playerClub[userId] = nil
    markDirty(clubId)

    -- Clear ClubId from player profile
    local pm = _G.ProfileManager
    if pm then
        local profile = pm.getProfile(player)
        if profile then profile.ClubId = "" pm.pushProfileToClient(player) end
    end

    -- Notify club
    notifyClubMembers(club, {
        Title = "Member Left",
        Body  = player.DisplayName .. " left the club.",
        Icon  = "👋",
    })
    pushClubToMembers(clubId)

    -- Clear any stale data for the leaving player
    clubDataRE:FireClient(player, nil) -- nil = not in a club

    SignalBus:Fire(Enums.Signal.ClubMemberLeft, club, player)
    print(("[ClubManager] %s left club '%s'"):format(player.Name, club.ClubName))
    return true, nil
end

--- Kick a member (Admin or Owner).
---@param actor Player
---@param targetUserId number
---@return boolean, string?
function ClubManager.kickMember(actor: Player, targetUserId: number): (boolean, string?)
    local clubId = _playerClub[actor.UserId]
    if not clubId then return false, "You are not in a club" end

    local club = _clubs[clubId]
    if not club then return false, "Club not found" end

    if not isAdminOrAbove(club, actor.UserId) then
        return false, "Insufficient permissions"
    end

    -- Cannot kick the owner
    if targetUserId == club.OwnerUserId then
        return false, "Cannot kick the club owner"
    end

    -- Admin cannot kick other admins (only owner can)
    local targetRole = getPlayerRole(club, targetUserId)
    if targetRole == Enums.ClubRole.Admin and not isOwner(club, actor.UserId) then
        return false, "Only the owner can kick an admin"
    end

    if not isMember(club, targetUserId) then
        return false, "Player is not in this club"
    end

    club.Roles[tostring(targetUserId)] = nil
    for i, uid in ipairs(club.Members) do
        if uid == targetUserId then table.remove(club.Members, i) break end
    end
    club.MemberCount = math.max(0, club.MemberCount - 1)
    _playerClub[targetUserId] = nil
    markDirty(clubId)

    -- Notify kicked player if online
    local kickedPlayer = Players:GetPlayerByUserId(targetUserId)
    if kickedPlayer then
        notifyRE:FireClient(kickedPlayer, {
            Title = "Removed from Club",
            Body  = "You were removed from '" .. club.ClubName .. "'",
            Icon  = "❌",
            Color = Color3.fromRGB(255, 80, 80),
        })
        clubDataRE:FireClient(kickedPlayer, nil)
        local pm = _G.ProfileManager
        if pm then
            local profile = pm.getProfile(kickedPlayer)
            if profile then profile.ClubId = "" pm.pushProfileToClient(kickedPlayer) end
        end
    end

    notifyClubMembers(club, {
        Title = "Member Removed",
        Body  = "A member was removed from the club.",
        Icon  = "❌",
    })
    pushClubToMembers(clubId)

    SignalBus:Fire(Enums.Signal.ClubUpdated, club)
    return true, nil
end

--- Promote a member to Admin.
---@param actor Player
---@param targetUserId number
---@return boolean, string?
function ClubManager.promoteMember(actor: Player, targetUserId: number): (boolean, string?)
    local clubId = _playerClub[actor.UserId]
    if not clubId then return false, "Not in a club" end
    local club = _clubs[clubId]
    if not club then return false, "Club not found" end

    if not isOwner(club, actor.UserId) then
        return false, "Only the owner can promote members"
    end

    local targetRole = getPlayerRole(club, targetUserId)
    if targetRole ~= Enums.ClubRole.Member then
        return false, "Player is not a Member or is already an Admin"
    end

    -- Check admin cap
    local adminCount = 0
    for _, role in pairs(club.Roles) do
        if role == Enums.ClubRole.Admin then adminCount += 1 end
    end
    if adminCount >= (CFG.MAX_ADMINS or 5) then
        return false, "Maximum admin count reached"
    end

    club.Roles[tostring(targetUserId)] = Enums.ClubRole.Admin
    markDirty(clubId)

    local promoted = Players:GetPlayerByUserId(targetUserId)
    if promoted then
        notifyRE:FireClient(promoted, {
            Title = "⭐ Promoted to Admin!",
            Body  = "You are now an Admin of '" .. club.ClubName .. "'",
            Icon  = "⭐",
            Color = Color3.fromRGB(255, 215, 0),
        })
    end
    pushClubToMembers(clubId)
    SignalBus:Fire(Enums.Signal.ClubUpdated, club)
    return true, nil
end

--- Demote an Admin to Member.
---@param actor Player
---@param targetUserId number
---@return boolean, string?
function ClubManager.demoteMember(actor: Player, targetUserId: number): (boolean, string?)
    local clubId = _playerClub[actor.UserId]
    if not clubId then return false, "Not in a club" end
    local club = _clubs[clubId]
    if not club then return false, "Club not found" end

    if not isOwner(club, actor.UserId) then
        return false, "Only the owner can demote members"
    end

    if getPlayerRole(club, targetUserId) ~= Enums.ClubRole.Admin then
        return false, "Player is not an Admin"
    end

    club.Roles[tostring(targetUserId)] = Enums.ClubRole.Member
    markDirty(clubId)

    local demoted = Players:GetPlayerByUserId(targetUserId)
    if demoted then
        notifyRE:FireClient(demoted, {
            Title = "Role Changed",
            Body  = "You are now a Member of '" .. club.ClubName .. "'",
            Icon  = "ℹ️",
        })
    end
    pushClubToMembers(clubId)
    SignalBus:Fire(Enums.Signal.ClubUpdated, club)
    return true, nil
end

--- Transfer club ownership.
---@param actor Player
---@param targetUserId number
---@return boolean, string?
function ClubManager.transferOwnership(actor: Player, targetUserId: number): (boolean, string?)
    local clubId = _playerClub[actor.UserId]
    if not clubId then return false, "Not in a club" end
    local club = _clubs[clubId]
    if not club then return false, "Club not found" end

    if not isOwner(club, actor.UserId) then
        return false, "Only the owner can transfer ownership"
    end

    if not isMember(club, targetUserId) then
        return false, "Target player is not in this club"
    end

    club.Roles[tostring(actor.UserId)]  = Enums.ClubRole.Admin
    club.Roles[tostring(targetUserId)]  = Enums.ClubRole.Owner
    club.OwnerUserId                    = targetUserId
    markDirty(clubId)

    local newOwner = Players:GetPlayerByUserId(targetUserId)
    if newOwner then
        notifyRE:FireClient(newOwner, {
            Title = "👑 New Club Owner!",
            Body  = "Ownership of '" .. club.ClubName .. "' has been transferred to you!",
            Icon  = "👑",
            Color = Color3.fromRGB(255, 215, 0),
        })
    end
    notifyRE:FireClient(actor, {
        Title = "Ownership Transferred",
        Body  = "You transferred ownership of '" .. club.ClubName .. "'.",
        Icon  = "✅",
    })
    pushClubToMembers(clubId)
    SignalBus:Fire(Enums.Signal.ClubUpdated, club)
    return true, nil
end

--- Disband the club (Owner only).
---@param actor Player
---@return boolean, string?
function ClubManager.disbandClub(actor: Player): (boolean, string?)
    local clubId = _playerClub[actor.UserId]
    if not clubId then return false, "Not in a club" end
    local club = _clubs[clubId]
    if not club then return false, "Club not found" end

    if not isOwner(club, actor.UserId) then
        return false, "Only the owner can disband the club"
    end

    -- Notify all members before wiping data
    notifyClubMembers(club, {
        Title = "Club Disbanded",
        Body  = "'" .. club.ClubName .. "' has been disbanded by the owner.",
        Icon  = "❌",
        Color = Color3.fromRGB(255, 80, 80),
    }, actor)
    notifyRE:FireClient(actor, {
        Title = "Club Disbanded",
        Body  = "You disbanded '" .. club.ClubName .. "'.",
        Icon  = "❌",
    })

    -- Clear all member club references
    local pm = _G.ProfileManager
    for _, uid in ipairs(club.Members or {}) do
        _playerClub[uid] = nil
        local p = Players:GetPlayerByUserId(uid)
        if p then
            clubDataRE:FireClient(p, nil)
            if pm then
                local profile = pm.getProfile(p)
                if profile then profile.ClubId = "" pm.pushProfileToClient(p) end
            end
        end
    end

    -- Delete from DataStore
    if _clubStore then
        task.spawn(function()
            pcall(function() _clubStore:RemoveAsync(getKey(clubId)) end)
        end)
    end

    _clubs[clubId]    = nil
    _dirtyClubs[clubId] = nil

    SignalBus:Fire(Enums.Signal.ClubDisbanded, clubId)
    print(("[ClubManager] Club '%s' disbanded by %s"):format(club.ClubName, actor.Name))
    return true, nil
end

--- Award Club XP after a match result.
--- Called by CricketGameplayService / MatchManager after match completion.
---@param userId number
---@param isWin boolean
---@param isTeamWin boolean
---@param isRankedWin boolean
function ClubManager.awardMatchXP(userId: number, isWin: boolean, isTeamWin: boolean, isRankedWin: boolean)
    local clubId = _playerClub[userId]
    if not clubId then return end
    local club = _clubs[clubId]
    if not club then return end

    local xpGain = CFG.XP_PER_MATCH_PLAYED or 10
    if isRankedWin then
        xpGain += (CFG.XP_PER_RANKED_WIN or 40)
    elseif isTeamWin and isWin then
        xpGain += (CFG.XP_PER_TEAM_WIN or 35)
    elseif isWin then
        xpGain += (CFG.XP_PER_WIN or 25)
    end

    club.XP         = club.XP + xpGain
    club.ClubMatches = club.ClubMatches + 1
    club.SeasonXP   = (club.SeasonXP or 0) + xpGain
    if isWin then
        club.ClubWins  = club.ClubWins + 1
        club.SeasonWins = (club.SeasonWins or 0) + 1
    end

    -- Level-up check
    local newLevel = getClubLevel(club.XP)
    if newLevel > club.Level then
        local oldLevel = club.Level
        club.Level = newLevel

        -- Grant level reward to all members
        local levelCfg = (CFG.LEVELS or {})[newLevel]
        if levelCfg and levelCfg.Reward then
            local inv = _G.InventoryManager
            for _, uid in ipairs(club.Members or {}) do
                local p = Players:GetPlayerByUserId(uid)
                if p and inv then
                    if levelCfg.Reward.Type == "Title" then
                        inv.grantItem(p, levelCfg.Reward.Id)
                    end
                end
            end
        end

        notifyClubMembers(club, {
            Title = ("🏅 Club Level %d!"):format(newLevel),
            Body  = ("'%s' reached Level %d! Keep playing to unlock more rewards."):format(club.ClubName, newLevel),
            Icon  = "🏅",
            Color = Color3.fromRGB(255, 215, 0),
        })
        SignalBus:Fire(Enums.Signal.ClubLevelUp, club, oldLevel, newLevel)
    end

    markDirty(clubId)
    pushClubToMembers(clubId)

    -- Update global leaderboard score
    local glbm = _G.GlobalLeaderboardManager
    if glbm then
        task.spawn(function()
            glbm.updateClubScore(clubId, club.ClubName, club.XP, club.ClubWins)
        end)
    end

    SignalBus:Fire(Enums.Signal.ClubXPEarned, club, userId, xpGain)
end

--- Award Club XP for event milestone completion.
---@param userId number
---@param bonus number
function ClubManager.awardEventBonus(userId: number, bonus: number)
    local clubId = _playerClub[userId]
    if not clubId then return end
    local club = _clubs[clubId]
    if not club then return end

    club.XP = club.XP + bonus
    club.SeasonXP = (club.SeasonXP or 0) + bonus

    local newLevel = getClubLevel(club.XP)
    if newLevel > club.Level then
        club.Level = newLevel
    end

    markDirty(clubId)
    SignalBus:Fire(Enums.Signal.ClubXPEarned, club, userId, bonus)
end

-- ─── Remote Handling ─────────────────────────────────────────────────────────

clubActionRE.OnServerEvent:Connect(function(player: Player, payload: any)
    if typeof(payload) ~= "table" then return end
    local action = payload.Action

    local function reply(ok: boolean, msg: string?)
        notifyRE:FireClient(player, {
            Title = ok and "✅ Success" or "❌ Error",
            Body  = msg or (ok and "Done!" or "Something went wrong."),
            Icon  = ok and "✅" or "❌",
        })
    end

    if action == "Create" then
        local ok, err = ClubManager.createClub(player, payload.Name or "", payload.Badge, payload.Description)
        if not ok then reply(false, err) end

    elseif action == "AcceptInvite" then
        local ok, err = ClubManager.acceptInvite(player)
        if not ok then reply(false, err) end

    elseif action == "RejectInvite" then
        ClubManager.rejectInvite(player)

    elseif action == "Leave" then
        local ok, err = ClubManager.leaveClub(player)
        if not ok then reply(false, err) end

    elseif action == "Invite" and payload.TargetUserId then
        local target = Players:GetPlayerByUserId(payload.TargetUserId)
        if target then
            local ok, err = ClubManager.invitePlayer(player, target)
            if not ok then reply(false, err) end
        else
            reply(false, "Player not found or not online")
        end

    elseif action == "Kick" and payload.TargetUserId then
        local ok, err = ClubManager.kickMember(player, payload.TargetUserId)
        if not ok then reply(false, err) end

    elseif action == "Promote" and payload.TargetUserId then
        local ok, err = ClubManager.promoteMember(player, payload.TargetUserId)
        if not ok then reply(false, err) end

    elseif action == "Demote" and payload.TargetUserId then
        local ok, err = ClubManager.demoteMember(player, payload.TargetUserId)
        if not ok then reply(false, err) end

    elseif action == "Transfer" and payload.TargetUserId then
        local ok, err = ClubManager.transferOwnership(player, payload.TargetUserId)
        if not ok then reply(false, err) end

    elseif action == "Disband" then
        local ok, err = ClubManager.disbandClub(player)
        if not ok then reply(false, err) end
    end
end)

-- ─── Player Lifecycle ─────────────────────────────────────────────────────────

Players.PlayerAdded:Connect(function(player: Player)
    -- Restore _playerClub index from profile ClubId on join
    task.delay(4, function() -- Wait for ProfileManager to load profile
        if not player.Parent then return end
        local pm = _G.ProfileManager
        if not pm then return end
        local profile = pm.getProfile(player)
        if not profile or not profile.ClubId or profile.ClubId == "" then return end

        local clubId = profile.ClubId

        -- Load from DataStore if not in memory
        if not _clubs[clubId] then
            local data = loadClub(clubId)
            if data and type(data) == "table" then
                _clubs[clubId] = data
                -- Rebuild playerClub index for all members
                for _, uid in ipairs(data.Members or {}) do
                    _playerClub[uid] = clubId
                end
                print(("[ClubManager] Loaded club '%s' from DataStore."):format(data.ClubName or clubId))
            else
                -- Club no longer exists — clear stale reference
                profile.ClubId = ""
                pm.pushProfileToClient(player)
                return
            end
        end

        _playerClub[player.UserId] = clubId
        -- Send club data to joining player
        task.wait(1)
        pushClubToMembers(clubId, player)
    end)
end)

Players.PlayerRemoving:Connect(function(player: Player)
    local userId = player.UserId
    _pendingInvites[userId] = nil

    -- Save club if this player is a member and it's dirty
    local clubId = _playerClub[userId]
    if clubId and _dirtyClubs[clubId] then
        task.spawn(function() saveClub(clubId) end)
    end
    -- Note: do NOT remove from _playerClub here — the club membership persists
end)

-- ─── Periodic Save ────────────────────────────────────────────────────────────

task.spawn(function()
    while true do
        task.wait(CFG.SAVE_INTERVAL or 300)
        for clubId in pairs(_dirtyClubs) do
            task.spawn(function() saveClub(clubId) end)
        end
    end
end)

game:BindToClose(function()
    print("[ClubManager] Server shutdown — saving all dirty clubs...")
    for clubId in pairs(_dirtyClubs) do
        saveClub(clubId)
    end
    -- Also save any club with online members
    for clubId in pairs(_clubs) do
        if not _dirtyClubs[clubId] then
            -- Non-dirty: safe skip
        end
    end
    task.wait(1)
end)

-- ─── Self Register ───────────────────────────────────────────────────────────
_G.ClubManager = ClubManager

print("[ClubManager] Online. Club system ready.")
