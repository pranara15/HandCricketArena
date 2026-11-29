--[[
    SignalBus.lua
    ══════════════════════════════════════════════════════════════════
    Centralised BindableEvent bus for decoupled in-process
    communication. Keeps modules loosely coupled — they fire events
    by name rather than holding direct references to each other.

    Each process (server / client) has its own SignalBus instance.
    Cross-boundary communication uses RemoteEvents (see RemoteService).

    Usage:
        local SignalBus = require(path.to.SignalBus)

        -- Listen
        SignalBus:Connect("CameraIntroComplete", function()
            -- enable player movement
        end)

        -- Fire
        SignalBus:Fire("CameraIntroComplete")

        -- One-shot
        SignalBus:Once("PlayerJoined", function(player)
            print(player.Name, "joined")
        end)

    Location in Studio: ReplicatedStorage > Shared > Signals > SignalBus
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local SignalBus = {}
SignalBus.__index = SignalBus

-- Internal registry: event name → BindableEvent
local _events: { [string]: BindableEvent } = {}

-- ─── Internal Helpers ─────────────────────────────────────────────────────────

local function getOrCreate(name: string): BindableEvent
    if typeof(name) ~= "string" or name == "" then
        warn("[SignalBus] Invalid signal name:", name, debug.traceback())
        name = "UNKNOWN_SIGNAL"
    end
    if not _events[name] then
        local be      = Instance.new("BindableEvent")
        be.Name       = name
        _events[name] = be
    end
    return _events[name]
end

-- ─── Public API ───────────────────────────────────────────────────────────────

--- Fire a named signal with optional arguments.
---@param name string
---@param ... any
function SignalBus:Fire(name: string, ...: any)
    getOrCreate(name):Fire(...)
end

--- Connect a persistent listener. Returns the RBXScriptConnection.
---@param name string
---@param callback function
---@return RBXScriptConnection
function SignalBus:Connect(name: string, callback: (...any) -> ()): RBXScriptConnection
    return getOrCreate(name).Event:Connect(callback)
end

-- Alias for compatibility
SignalBus.On = SignalBus.Connect

--- Connect a one-shot listener; auto-disconnects after first fire.
---@param name string
---@param callback function
function SignalBus:Once(name: string, callback: (...any) -> ())
    local conn: RBXScriptConnection
    conn = getOrCreate(name).Event:Connect(function(...)
        conn:Disconnect()
        callback(...)
    end)
end

--- Wait for a named signal (yields the calling thread).
--- Returns the fired arguments.
---@param name string
---@return any
function SignalBus:Wait(name: string): ...any
    return getOrCreate(name).Event:Wait()
end

--- Destroy all BindableEvents. Call on server shutdown / test cleanup.
function SignalBus:Destroy()
    for _, be in pairs(_events) do
        be:Destroy()
    end
    _events = {}
end

return SignalBus
