--[[
    InputController.client.lua
    ══════════════════════════════════════════════════════════════════
    Unified input abstraction layer.

    Captures Keyboard / Gamepad / Touch inputs and fires named signals
    on SignalBus so other controllers don't need to import
    UserInputService directly.

    Supported actions:
      Interact   — E key, Gamepad ButtonX, Mobile tap-on-prompt
      Sprint     — Shift hold (future)
      ToggleHUD  — Tab key
      OpenLeaderboard — L key

    Location in Studio: StarterPlayer > StarterPlayerScripts > Controllers > InputController
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService  = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local InputController = {}

-- ─── Binding Map ──────────────────────────────────────────────────────────────
-- Each entry: { signal, keys, gamepads? }
local BINDINGS = {
    Interact       = { Keys = { Enum.KeyCode.E }, Buttons = { Enum.KeyCode.ButtonX } },
    ToggleHUD      = { Keys = { Enum.KeyCode.Tab } },
    OpenLeaderboard = { Keys = { Enum.KeyCode.L } },
}

-- ─── Public API ───────────────────────────────────────────────────────────────
function InputController.init()
    -- Keyboard / Gamepad via ContextActionService (supports mobile binding too)
    for actionName, binding in pairs(BINDINGS) do
        local allKeys = {}
        for _, k in ipairs(binding.Keys or {}) do table.insert(allKeys, k) end
        for _, k in ipairs(binding.Buttons or {}) do table.insert(allKeys, k) end

        ContextActionService:BindAction(
            "HCA_" .. actionName,
            function(_, inputState, _)
                if inputState == Enum.UserInputState.Begin then
                    SignalBus:Fire("Input_" .. actionName)
                end
                return Enum.ContextActionResult.Pass  -- don't sink the input
            end,
            false,  -- don't create mobile button (handled manually where needed)
            table.unpack(allKeys)
        )
    end

    -- Dedicated mobile "Interact" button created by InteractionController
    -- when a prompt is shown — InputController just fires the signal.

    print("[InputController] Bindings registered.")
end

--- Check if a key is currently held (for sprint, aim, etc.)
---@param keyCode Enum.KeyCode
---@return boolean
function InputController.isKeyHeld(keyCode: Enum.KeyCode): boolean
    return UserInputService:IsKeyDown(keyCode)
end

--- Returns true if the client is on a touch device.
function InputController.isTouchDevice(): boolean
    return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

--- Returns true if a gamepad is connected.
function InputController.hasGamepad(): boolean
    return UserInputService.GamepadEnabled
end

return InputController
