--[[
    ServerRegistry.server.lua
    ══════════════════════════════════════════════════════════════════
    Universe Server Instance & Room Code Registry for Hand Cricket Arena.

    WHY THIS MODULE EXISTS:
      Maintains authoritative tracking of active server instances across the
      entire experience (Lobby Servers, Reserved Match Servers, Tournament
      Servers, Private Rooms). Provides room code generation (e.g. "CRK789")
      and validation for custom private match lobbies.

    HOW IT CONNECTS:
      PrivateServerManager / MatchManager / PartyManager
          ↓  registers servers & allocates private room codes
      ServerRegistry  (this file)
          ↓  read by TeleportManager & RemoteService (GetPrivateRoomData)

    Location in Studio: ServerScriptService > Services > ServerRegistry
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))

-- Active server registry: _servers[serverId] = ServerRecord
local _servers: { [string]: table } = {}

-- Private Room code registry: _rooms[roomCode] = PrivateRoom
local _rooms: { [string]: table } = {}

-- ─── Helper Functions ─────────────────────────────────────────────────────────

local function generateRoomCode(): string
    local chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789" -- No confusing I, O, 0, 1
    local code = "CRK"
    for i = 1, (GameConfig.PRIVATE_ROOMS.CODE_LENGTH or 6) - 3 do
        local r = math.random(1, #chars)
        code = code .. chars:sub(r, r)
    end
    return code
end

-- ─── Public API ───────────────────────────────────────────────────────────────
local ServerRegistry = {}

--- Register a new server instance record
---@param serverId string
---@param serverType string  Enums.ServerType
---@param matchId string?
---@return table serverRecord
function ServerRegistry.registerServer(serverId: string, serverType: string, matchId: string?): table
    local record = {
        ServerId    = serverId,
        ServerType  = serverType or Enums.ServerType.Match,
        MatchId     = matchId,
        CreatedAt   = os.clock(),
        Players     = {},
        MaxCapacity = 2,
    }
    _servers[serverId] = record
    print(("[ServerRegistry] Registered %s server: %s (Match: %s)"):format(serverType, serverId, tostring(matchId)))
    return record
end

--- Unregister a server instance
---@param serverId string
function ServerRegistry.unregisterServer(serverId: string)
    _servers[serverId] = nil
end

--- Lookup server details
---@param serverId string
---@return table?
function ServerRegistry.getServer(serverId: string): table?
    return _servers[serverId]
end

--- Create a private room with a unique room code
---@param host Player
---@return table privateRoom
function ServerRegistry.createPrivateRoom(host: Player): table
    -- Clean up any existing room hosted by player
    for code, room in pairs(_rooms) do
        if room.Host == host then
            _rooms[code] = nil
        end
    end

    local code = generateRoomCode()
    while _rooms[code] do
        code = generateRoomCode()
    end

    local room = {
        RoomCode   = code,
        Host       = host,
        AccessCode = nil, -- Set once reserved via TeleportService
        State      = Enums.RoomState.Waiting,
        CreatedAt  = os.clock(),
        Players    = { host },
    }

    _rooms[code] = room
    print(("[ServerRegistry] Created Private Room code: %s (Host: %s)"):format(code, host.Name))
    return room
end

--- Get room info by code
---@param roomCode string
---@return table?
function ServerRegistry.getRoomData(roomCode: string): table?
    local room = _rooms[roomCode:upper()]
    if not room then return nil end
    return {
        RoomCode  = room.RoomCode,
        HostName  = room.Host and room.Host.DisplayName or "Host",
        State     = room.State,
        PlayerCount = #room.Players,
    }
end

--- Remove private room
---@param roomCode string
function ServerRegistry.closeRoom(roomCode: string)
    _rooms[roomCode:upper()] = nil
end

-- ─── Self Register ───────────────────────────────────────────────────────────
_G.ServerRegistry = ServerRegistry

print("[ServerRegistry] Online. Universe server instance registry ready.")
