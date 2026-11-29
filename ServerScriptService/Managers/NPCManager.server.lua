--[[
    NPCManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Manages all lobby NPCs:
      • Builds NPC models from primitive Parts (no imported rigs)
      • Runs idle sway animations via TweenService sin-wave loops
      • Cycles speech bubble lines every few seconds
      • Broadcasts speech line changes to clients via RemoteEvent

    NPC Anatomy (built from Parts):
      Root       — invisible anchor (PrimaryPart)
      HRP        — invisible torso root
      Head       — sphere with face-like material
      Torso      — box with team colour
      LeftArm / RightArm — cylinders
      LeftLeg / RightLeg — cylinders
      Hat        — cylinder cap
      NameTag    — BillboardGui
      BubbleRoot — BillboardGui (speech bubble, client-controlled)

    Idle animation: RunService loop oscillates arm CFrames via sin wave
    (no uploaded AnimationIds required).

    Location in Studio: ServerScriptService > Managers > NPCManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Enums      = require(Shared:WaitForChild("Constants"):WaitForChild("Enums"))

local Remotes    = ReplicatedStorage:WaitForChild("Remotes", 15)
local Events     = Remotes:WaitForChild("Events", 10)
local bubbleRE   = Events:WaitForChild(Enums.RemoteEvent.NPCBubbleUpdate, 10) :: RemoteEvent

local NPCManager = {}

-- ─── Internal State ───────────────────────────────────────────────────────────
local spawnedNPCs: { { [string]: any } } = {}

-- ─── Part Builder Helpers ─────────────────────────────────────────────────────
local function newPart(parent: Instance, name: string, size: Vector3, color: Color3, material: Enum.Material?): Part
    local p          = Instance.new("Part")
    p.Name           = name
    p.Size           = size
    p.Anchored       = false
    p.CanCollide     = false
    p.CastShadow     = false
    p.Color          = color
    p.Material       = material or Enum.Material.SmoothPlastic
    p.Parent         = parent
    return p
end

local function weld(part0: BasePart, part1: BasePart, offset: CFrame): WeldConstraint
    local wc      = Instance.new("WeldConstraint")
    wc.Part0      = part0
    wc.Part1      = part1
    part1.CFrame  = part0.CFrame * offset
    wc.Parent     = part0
    return wc
end

-- ─── Build a Single NPC Model ─────────────────────────────────────────────────
local function buildNPC(def: { [string]: any }, parent: Instance): Model
    local model          = Instance.new("Model")
    model.Name           = def.Name
    model.Parent         = parent

    local SKIN     = def.HeadColor
    local SHIRT    = def.ShirtColor
    local HAT      = def.HatColor
    local PANTS    = Color3.fromRGB(50, 50, 60)

    -- Root (invisible anchor at ground level)
    local root           = Instance.new("Part")
    root.Name            = "Root"
    root.Size            = Vector3.new(2, 0.1, 1)
    root.Anchored        = true
    root.Transparency    = 1
    root.CanCollide      = false
    root.CFrame          = CFrame.new(def.Position) * CFrame.Angles(0, math.rad(def.Rotation), 0)
    root.Parent          = model
    model.PrimaryPart    = root

    -- Torso
    local torso = newPart(model, "Torso", Vector3.new(2, 2.5, 1), SHIRT)
    torso.Anchored = false
    weld(root, torso, CFrame.new(0, 2.6, 0))

    -- Head
    local head = newPart(model, "Head", Vector3.new(1.4, 1.4, 1.4), SKIN)
    local headMesh = Instance.new("SpecialMesh")
    headMesh.MeshType = Enum.MeshType.Sphere
    headMesh.Parent = head
    weld(torso, head, CFrame.new(0, 1.95, 0))

    -- Hat
    local hat = newPart(model, "Hat", Vector3.new(1.5, 0.6, 1.5), HAT)
    local hatMesh = Instance.new("CylinderMesh")
    hatMesh.Parent = hat
    weld(head, hat, CFrame.new(0, 0.85, 0))

    -- Hat brim (flat cylinder)
    local brim = newPart(model, "HatBrim", Vector3.new(2, 0.2, 2), HAT)
    local brimMesh = Instance.new("CylinderMesh")
    brimMesh.Parent = brim
    weld(head, brim, CFrame.new(0, 0.58, 0))

    -- Left Arm
    local leftArm = newPart(model, "LeftArm", Vector3.new(0.7, 2.4, 0.7), SKIN)
    local laMesh  = Instance.new("CylinderMesh")
    laMesh.Parent = leftArm
    weld(torso, leftArm, CFrame.new(-1.35, 0, 0))

    -- Right Arm
    local rightArm = newPart(model, "RightArm", Vector3.new(0.7, 2.4, 0.7), SKIN)
    local raMesh   = Instance.new("CylinderMesh")
    raMesh.Parent  = rightArm
    weld(torso, rightArm, CFrame.new(1.35, 0, 0))

    -- Left Leg
    local leftLeg  = newPart(model, "LeftLeg", Vector3.new(0.85, 2.4, 0.85), PANTS)
    local llMesh   = Instance.new("CylinderMesh")
    llMesh.Parent  = leftLeg
    weld(torso, leftLeg, CFrame.new(-0.55, -2.4, 0))

    -- Right Leg
    local rightLeg = newPart(model, "RightLeg", Vector3.new(0.85, 2.4, 0.85), PANTS)
    local rlMesh   = Instance.new("CylinderMesh")
    rlMesh.Parent  = rightLeg
    weld(torso, rightLeg, CFrame.new(0.55, -2.4, 0))

    -- Face (flat disc on front of head for visual interest)
    local face       = newPart(model, "Face", Vector3.new(1.1, 0.7, 0.1), SKIN)
    face.Transparency = 0.6
    weld(head, face, CFrame.new(0, -0.1, 0.72))

    -- Eye Left
    local eyeL = newPart(model, "EyeL", Vector3.new(0.25, 0.25, 0.12), Color3.fromRGB(30, 30, 30))
    weld(head, eyeL, CFrame.new(-0.28, 0.05, 0.70))

    -- Eye Right
    local eyeR = newPart(model, "EyeR", Vector3.new(0.25, 0.25, 0.12), Color3.fromRGB(30, 30, 30))
    weld(head, eyeR, CFrame.new(0.28, 0.05, 0.70))

    -- Name tag BillboardGui
    local nameTag            = Instance.new("BillboardGui")
    nameTag.Name             = "NameTag"
    nameTag.Size             = UDim2.new(0, 200, 0, 40)
    nameTag.StudsOffset      = Vector3.new(0, 2.5, 0)
    nameTag.AlwaysOnTop      = false
    nameTag.MaxDistance      = 40
    nameTag.Parent           = head

    local nameLabel          = Instance.new("TextLabel")
    nameLabel.Size           = UDim2.new(1, 0, 1, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text           = def.Name
    nameLabel.TextColor3     = Color3.fromRGB(255, 255, 255)
    nameLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    nameLabel.TextStrokeTransparency = 0.6
    nameLabel.Font           = Enum.Font.GothamBold
    nameLabel.TextScaled     = true
    nameLabel.Parent         = nameTag

    -- Speech bubble BillboardGui (content driven by NPCBubbleController client-side)
    local bubble             = Instance.new("BillboardGui")
    bubble.Name              = "SpeechBubble"
    bubble.Size              = UDim2.new(0, 280, 0, 70)
    bubble.StudsOffset       = Vector3.new(0, 4.5, 0)
    bubble.AlwaysOnTop       = false
    bubble.MaxDistance       = 30
    bubble.Parent            = head

    -- Background frame
    local bubbleBg           = Instance.new("Frame")
    bubbleBg.Name            = "Bg"
    bubbleBg.Size            = UDim2.new(1, 0, 1, 0)
    bubbleBg.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    bubbleBg.BackgroundTransparency = 0.15
    bubbleBg.Parent          = bubble

    local corner             = Instance.new("UICorner")
    corner.CornerRadius      = UDim.new(0, 10)
    corner.Parent            = bubbleBg

    local stroke             = Instance.new("UIStroke")
    stroke.Color             = Color3.fromRGB(200, 200, 200)
    stroke.Thickness         = 2
    stroke.Parent            = bubbleBg

    local bubbleLbl          = Instance.new("TextLabel")
    bubbleLbl.Name           = "Text"
    bubbleLbl.Size           = UDim2.new(0.9, 0, 0.8, 0)
    bubbleLbl.Position       = UDim2.new(0.05, 0, 0.1, 0)
    bubbleLbl.BackgroundTransparency = 1
    bubbleLbl.Text           = def.Lines[1] or ""
    bubbleLbl.TextColor3     = Color3.fromRGB(30, 30, 30)
    bubbleLbl.Font           = Enum.Font.Gotham
    bubbleLbl.TextScaled     = true
    bubbleLbl.TextWrapped    = true
    bubbleLbl.Parent         = bubbleBg

    -- PointLight for NPC presence
    local light              = Instance.new("PointLight")
    light.Brightness         = 1.2
    light.Range              = 12
    light.Color              = HAT
    light.Parent             = torso

    return model
end

-- ─── Idle Animation Loop ──────────────────────────────────────────────────────
-- Gently sways each NPC's torso using a sin wave on the whole model's root CFrame.
local function startIdleAnimation(model: Model, def: { [string]: any })
    local baseRotY = math.rad(def.Rotation)
    local basePos  = def.Position
    local t        = math.random() * math.pi * 2   -- random phase offset

    task.spawn(function()
        while model.Parent do
            t += 0.04
            local sway  = math.sin(t * 0.8) * 0.03    -- subtle body lean
            local bobY  = math.sin(t * 1.2) * 0.06    -- vertical breathing bob
            if model.PrimaryPart then
                model:SetPrimaryPartCFrame(
                    CFrame.new(basePos + Vector3.new(0, bobY, 0))
                    * CFrame.Angles(sway, baseRotY + math.sin(t * 0.4) * 0.05, 0)
                )
            end
            task.wait(0.05)   -- 20 Hz
        end
    end)
end

-- ─── Speech Bubble Cycling ────────────────────────────────────────────────────
local function startSpeechCycle(model: Model, def: { [string]: any })
    local lines     = def.Lines
    local lineIndex = 1

    task.spawn(function()
        while model.Parent do
            task.wait(math.random(5, 9))   -- random interval between 5 and 9 s

            lineIndex = (lineIndex % #lines) + 1
            local newLine = lines[lineIndex]

            -- Update the BillboardGui directly on server
            local head = model:FindFirstChild("Head")
            if head then
                local bubble = head:FindFirstChild("SpeechBubble")
                if bubble then
                    local bg = bubble:FindFirstChild("Bg")
                    if bg then
                        local lbl = bg:FindFirstChild("Text")
                        if lbl then
                            lbl.Text = newLine
                        end
                    end
                end
            end

            -- Also notify clients for any client-side animation (optional)
            bubbleRE:FireAllClients({
                NPCName = def.Name,
                Line    = newLine,
            })
        end
    end)
end

-- ─── Occasional Turn ──────────────────────────────────────────────────────────
-- Randomly turns NPC to face slightly different direction.
local function startOccasionalTurn(model: Model, def: { [string]: any })
    task.spawn(function()
        while model.Parent do
            task.wait(math.random(8, 20))
            local turnOffset = math.random(-30, 30)
            local targetY    = math.rad(def.Rotation + turnOffset)

            -- Tween the root's CFrame rotation
            if model.PrimaryPart then
                local basePos = def.Position
                TweenService:Create(
                    model.PrimaryPart,
                    TweenInfo.new(1.0, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    { CFrame = CFrame.new(basePos) * CFrame.Angles(0, targetY, 0) }
                ):Play()
            end
        end
    end)
end

-- ─── Public: Spawn All NPCs ───────────────────────────────────────────────────
function NPCManager.spawnAll(lobbyFolder: Folder)
    local npcsFolder  = Instance.new("Folder")
    npcsFolder.Name   = "NPCs"
    npcsFolder.Parent = lobbyFolder

    for _, def in ipairs(GameConfig.NPCS) do
        local model = buildNPC(def, npcsFolder)
        startIdleAnimation(model, def)
        startSpeechCycle(model, def)
        startOccasionalTurn(model, def)
        spawnedNPCs[#spawnedNPCs + 1] = { Model = model, Def = def }
    end
end

-- Register API into _G so LobbyManager (a sibling Script) can call us
_G["NPCManager"] = NPCManager

print("[NPCManager] Initialized.")
