--[[
    NPCBubbleController.client.lua
    ══════════════════════════════════════════════════════════════════
    Handles client-side NPC speech bubble presentation.

    Listens for NPCBubbleUpdate RemoteEvent from the server and plays
    a text-fade animation on the matching NPC's SpeechBubble
    BillboardGui.

    Also handles the proximity-based bubble visibility: hides speech
    bubble "Text" if the NPC is farther than MAX_DIST studs from the
    local player's character.

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > NPCBubbleController
    Type: ModuleScript (required by LobbyController)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players           = game:GetService("Players")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local LocalPlayer = Players.LocalPlayer

local NPCBubbleController = {}

local MAX_DIST = 32  -- studs — beyond this, hide bubble
local _npcCache: { [string]: any } = {}  -- [NPCName] = { model, bubbleLbl, bgFrame }

-- ─── Find NPC by name in workspace ───────────────────────────────────────────
local function findNPC(name: string)
    if _npcCache[name] then return _npcCache[name] end

    local lobby = workspace:FindFirstChild("Lobby")
    if not lobby then return nil end
    local npcs  = lobby:FindFirstChild("NPCs")
    if not npcs  then return nil end
    local model = npcs:FindFirstChild(name)
    if not model then return nil end

    local head  = model:FindFirstChild("Head")
    if not head then return nil end
    local bubble = head:FindFirstChild("SpeechBubble")
    if not bubble then return nil end
    local bg = bubble:FindFirstChild("Bg")
    if not bg then return nil end
    local lbl = bg:FindFirstChild("Text") :: TextLabel?

    local entry = { model = model, bg = bg, lbl = lbl }
    _npcCache[name] = entry
    return entry
end

-- ─── Animate text change ──────────────────────────────────────────────────────
local function animateTextChange(entry, newText: string)
    if not entry.lbl then return end
    local lbl = entry.lbl

    -- Fade out
    TweenService:Create(lbl, TweenInfo.new(0.25, Enum.EasingStyle.Sine), {
        TextTransparency = 1
    }):Play()
    task.wait(0.28)
    lbl.Text = newText
    -- Fade in
    TweenService:Create(lbl, TweenInfo.new(0.35, Enum.EasingStyle.Sine), {
        TextTransparency = 0
    }):Play()
end

-- ─── Proximity Visibility Loop ────────────────────────────────────────────────
local function startProximityLoop()
    RunService.Heartbeat:Connect(function()
        local char = LocalPlayer.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
        if not hrp then return end

        local playerPos = hrp.Position

        local lobby = workspace:FindFirstChild("Lobby")
        if not lobby then return end
        local npcs = lobby:FindFirstChild("NPCs")
        if not npcs then return end

        for _, npcModel in ipairs(npcs:GetChildren()) do
            local head = npcModel:FindFirstChild("Head") :: BasePart?
            if not head then continue end
            local bubble = head:FindFirstChild("SpeechBubble") :: BillboardGui?
            if not bubble then continue end

            local dist = (head.Position - playerPos).Magnitude
            bubble.Enabled = dist <= MAX_DIST
        end
    end)
end

-- ─── Public API ───────────────────────────────────────────────────────────────
function NPCBubbleController.init()
    local Remotes  = ReplicatedStorage:WaitForChild("Remotes", 15)
    local Events   = Remotes:WaitForChild("Events", 10)
    local bubbleRE = Events:WaitForChild(Enums.RemoteEvent.NPCBubbleUpdate, 10) :: RemoteEvent

    bubbleRE.OnClientEvent:Connect(function(data: { NPCName: string, Line: string })
        local entry = findNPC(data.NPCName)
        if entry then
            animateTextChange(entry, data.Line)
        end
    end)

    startProximityLoop()

    print("[NPCBubbleController] Initialised.")
end

return NPCBubbleController
