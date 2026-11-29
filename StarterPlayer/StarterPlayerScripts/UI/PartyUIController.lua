--[[
    PartyUIController.client.lua
    ══════════════════════════════════════════════════════════════════
    Client Party UI Overlay Controller for Phase 2B/3.

    WHY THIS MODULE EXISTS:
      Manages displaying party member lists, party leader badges, and party actions
      (leaving party, accepting invites) on the client screen.

    HOW IT CONNECTS:
      NetworkManager (SignalBus "PartyUpdated") ──> PartyUIController (this file)
                                                       ├─ updates PartyPanel ScreenGui
                                                       └─ fires PartyAction to NetworkManager

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > PartyUIController
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")

local Shared      = ReplicatedStorage:WaitForChild("Shared")
local Enums       = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))
local SignalBus   = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local TweenUtil   = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))

local NetworkManager = require(script.Parent.Parent:WaitForChild("Systems"):WaitForChild("NetworkManager"))

local LocalPlayer = Players.LocalPlayer
local GUI         = LocalPlayer.PlayerGui

local PartyUIController = {}

local function getPartyGui(): ScreenGui?
    return GUI:WaitForChild("PartyPanel", 5) :: ScreenGui?
end

local function updatePartyWidget(partyData: table?)
    local sg = getPartyGui()
    if not sg then return end

    if not partyData or (partyData.MemberCount or 0) <= 1 then
        sg.Enabled = false
        return
    end

    sg.Enabled = true
    local bg = sg:FindFirstChild("BG")
    if not bg then return end

    local memberListLabel = bg:FindFirstChild("MemberList") :: TextLabel?
    if memberListLabel and partyData.Members then
        memberListLabel.Text = table.concat(partyData.Members, "\n")
    end
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function PartyUIController.init()
    SignalBus:Connect(Enums.Signal.PartyUpdated, function(partyData: table)
        updatePartyWidget(partyData)
    end)

    task.delay(1, function()
        local sg = getPartyGui()
        if not sg then return end
        local bg = sg:FindFirstChild("BG")
        if not bg then return end

        local leaveBtn = bg:FindFirstChild("LeavePartyBtn") :: TextButton?
        if leaveBtn then
            leaveBtn.Activated:Connect(function()
                NetworkManager.fireServer(Enums.RemoteEvent.PartyAction, { Action = "Leave" })
            end)
        end
    end)

    print("[PartyUIController] Initialized with party overlay support.")
end

return PartyUIController
