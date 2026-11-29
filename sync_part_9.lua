local target = game.ServerScriptService.Systems.InteractionSystem
if not target then
    local parent = game.ServerScriptService.Systems
    target = Instance.new("Script")
    target.Name = "InteractionSystem"
    target.Parent = parent
end
target.Source = [====[
--[[
    InteractionSystem.server.lua
    ══════════════════════════════════════════════════════════════════
    Server-side proximity detection for interactable objects.

    Tagged objects (via CollectionService) are continuously monitored.
    When any player is within GameConfig.INTERACTION_RADIUS of a tagged
    part, an AreaEntered RemoteEvent is fired to that player's client.
    The client-side InteractionController handles showing the prompt UI.

    Handles:
      • Polling proximity each heartbeat tick
      • Firing AreaEntered / leaving events to clients
      • Listening for InteractObject events from clients (routes to
        appropriate handler; gameplay handlers added in Phase 2)

    Location in Studio: ServerScriptService > Systems > InteractionSystem
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local CollectionService  = game:GetService("CollectionService")
local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local Remotes    = ReplicatedStorage:WaitForChild("Remotes", 15)
local Events     = Remotes:WaitForChild("Events", 10)
local areaRE     = Events:WaitForChild(Enums.RemoteEvent.AreaEntered,    10) :: RemoteEvent
local interactRE = Events:WaitForChild(Enums.RemoteEvent.InteractObject, 10) :: RemoteEvent
local notifyRE   = Events:WaitForChild(Enums.RemoteEvent.NotificationPush, 10) :: RemoteEvent

local RADIUS = GameConfig.INTERACTION_RADIUS

-- Build lookup: tag → interactable config
local tagLookup: { [string]: { [string]: any } } = {}
for _, def in ipairs(GameConfig.INTERACTABLES) do
    tagLookup[def.Tag] = def
end

-- Per-player state: which tags the player is currently "inside"
-- playerState[player] = { [tag] = true }
local playerState: { [Player]: { [string]: boolean } } = {}

Players.PlayerAdded:Connect(function(player)
    playerState[player] = {}
end)
Players.PlayerRemoving:Connect(function(player)
    playerState[player] = nil
end)

-- Initialise already-present players
for _, player in ipairs(Players:GetPlayers()) do
    playerState[player] = {}
end

-- ─── Proximity Loop ───────────────────────────────────────────────────────────
-- Runs every 0.2 s (5 Hz) — sufficient for proximity checks.
local POLL_INTERVAL = 0.2
local accumulator   = 0

RunService.Heartbeat:Connect(function(dt)
    accumulator += dt
    if accumulator < POLL_INTERVAL then return end
    accumulator = 0

    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        if not character then continue end
        local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
        if not hrp then continue end

        local state = playerState[player]
        if not state then continue end

        local playerPos = hrp.Position

        for tag, def in pairs(tagLookup) do
            -- Collect all parts with this tag
            local tagged = CollectionService:GetTagged(tag)
            local inRange = false

            for _, part in ipairs(tagged) do
                if part:IsA("BasePart") then
                    local dist = (part.Position - playerPos).Magnitude
                    if dist <= RADIUS then
                        inRange = true
                        break
                    end
                end
            end

            if inRange and not state[tag] then
                -- Entered range — notify client
                state[tag] = true
                areaRE:FireClient(player, { Tag = tag, Label = def.Label, Icon = def.Icon, Entered = true })

            elseif not inRange and state[tag] then
                -- Left range — notify client
                state[tag] = nil
                areaRE:FireClient(player, { Tag = tag, Label = def.Label, Icon = def.Icon, Entered = false })
            end
        end
    end
end)

-- ─── Handle Interact Requests from Clients ────────────────────────────────────
interactRE.OnServerEvent:Connect(function(player: Player, tag: string)
    -- Safety: confirm player is actually in range before acting
    local character = player.Character
    if not character then return end
    local hrp = character:FindFirstChild("HumanoidRootPart") :: BasePart?
    if not hrp then return end

    local tagged = CollectionService:GetTagged(tag)
    local inRange = false
    for _, part in ipairs(tagged) do
        if part:IsA("BasePart") then
            if (part.Position - hrp.Position).Magnitude <= RADIUS * 1.5 then
                inRange = true
                break
            end
        end
    end

    if not inRange then return end

    -- Route to specific handlers
    if tag == "QueueRanked" or tag == "QueueTeam2v2" or tag == "QueueTeam3v3" then
        local queueType
        if tag == "QueueRanked" then
            queueType = Enums.QueueType.Ranked
        elseif tag == "QueueTeam2v2" then
            queueType = Enums.QueueType.Team2v2
        elseif tag == "QueueTeam3v3" then
            queueType = Enums.QueueType.Team3v3
        end
        
        local qm = _G.QueueManager
        if qm then
            local ok, err = qm.joinQueue(player, queueType)
            if not ok and err then
                notifyRE:FireClient(player, {
                    Title = "Queue Warning",
                    Body  = err,
                    Icon  = "⚠️",
                    Color = Color3.fromRGB(220, 60, 60),
                })
            end
        end

    elseif tag == "PracticeEntrance" then
        notifyRE:FireClient(player, {
            Title = "Practice Nets",
            Body  = "Starting Practice Match against CPU Bot...",
            Icon  = "🏏",
            Color = Color3.fromRGB(60, 200, 90),
        })
        task.delay(1, function()
            local cgs = _G.CricketGameplayService
            if cgs and cgs.startSoloTest then
                cgs.startSoloTest(player)
            end
        end)

    elseif tag == "ShopEntrance" then
        -- Opened directly on client via SignalBus, server confirms
        print(("[InteractionSystem] %s interacted with Shop Entrance"):format(player.Name))

    elseif tag == "LuckySpinArea" then
        -- Opened directly on client via SignalBus, server confirms
        print(("[InteractionSystem] %s interacted with Lucky Spin Area"):format(player.Name))

    elseif tag == "TournamentGate" then
        notifyRE:FireClient(player, {
            Title = "Tournament",
            Body  = "Tournaments launching next update!",
            Icon  = "🏆",
        })

    elseif tag == "Bench" then
        -- Could trigger a sit animation in Phase 2
        notifyRE:FireClient(player, {
            Title = "Relaxing...",
            Body  = "Enjoy the view!",
            Icon  = "🪑",
        })
    end
end)

print("[InteractionSystem] Running.")

]====]
return "Synced InteractionSystem"
