--[[
    SettingsUI.lua
    ══════════════════════════════════════════════════════════════════
    Phase 8: Game settings modal (Music, SFX, Arena Lighting, VFX, Camera).

    RESPONSIBILITIES:
      • Background Music Toggle (Mute / Unmute with real-time SoundService manipulation)
      • Sound Effects (SFX) Toggle (Global SFX mute flag & SoundService suppression)
      • Interactive Arena Lighting Cycle (Day ☀️ / Sunset 🌇 / Night 🌙)
      • Match Cinematic Cameras & Camera Shake Toggle (ON / OFF)
      • Particle VFX & Performance Mode (HIGH ✨ / LOW ⚡)
      • Commentary Ticker Toggle (ON 💬 / OFF 🔇)
      • Reset to Defaults button
      • Clean dark navy & gold UI modal with smooth open/close animations

    Location in Studio: StarterPlayer > StarterPlayerScripts > UI > SettingsUI
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")
local SoundService      = game:GetService("SoundService")
local Lighting          = game:GetService("Lighting")
local Workspace         = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local Shared     = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local SignalBus  = require(Shared:WaitForChild("Signals"):WaitForChild("SignalBus"))
local TweenUtil  = require(Shared:WaitForChild("Utilities"):WaitForChild("TweenUtil"))

local SettingsUI = {}
local _initialized = false
local _screenGui: ScreenGui? = nil
local _mainPanel: Frame?     = nil

-- Setting States
local _musicMuted        = false
local _sfxMuted          = false
local _currentLighting   = "Day"
local _cameraShakeOff    = false
local _lowVFXMode        = false
local _commentaryOff     = false

local LIGHTING_OPTIONS = { "Day", "Sunset", "Night" }
local LIGHTING_DISPLAY = {
    Day    = { Text = "DAY ☀️",    Color = Color3.fromRGB(255, 215, 0) },
    Sunset = { Text = "SUNSET 🌇", Color = Color3.fromRGB(255, 130, 60) },
    Night  = { Text = "NIGHT 🌙",  Color = Color3.fromRGB(120, 160, 255) },
}

local GOLD  = Color3.fromRGB(255, 215, 0)
local DARK  = Color3.fromRGB(10, 14, 30)
local NAVY  = Color3.fromRGB(16, 24, 52)
local WHITE = Color3.fromRGB(240, 240, 240)
local GREY  = Color3.fromRGB(160, 165, 185)
local GREEN = Color3.fromRGB(40, 180, 80)
local RED   = Color3.fromRGB(220, 60, 60)
local BLUE  = Color3.fromRGB(50, 130, 240)

local function frame(parent, name, size, pos, color, alpha)
    local f = Instance.new("Frame")
    f.Name = name; f.Size = size; f.Position = pos or UDim2.new()
    f.BackgroundColor3 = color or DARK; f.BackgroundTransparency = alpha or 0
    f.BorderSizePixel = 0; f.Parent = parent; return f
end

local function label(parent, name, text, size, pos, color, fontSize, xAlign)
    local l = Instance.new("TextLabel")
    l.Name = name; l.Size = size; l.Position = pos or UDim2.new()
    l.Text = text; l.TextColor3 = color or WHITE
    l.TextSize = fontSize or 14; l.Font = Enum.Font.GothamBold
    l.BackgroundTransparency = 1; l.TextXAlignment = xAlign or Enum.TextXAlignment.Center
    l.Parent = parent; return l
end

local function corner(parent, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = parent; return c
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke"); s.Color = color or GOLD; s.Thickness = thickness or 1.5; s.Parent = parent; return s
end

-- ─── Setting Action Handlers ───────────────────────────────────────────────────

local function applyMusicSetting(muted: boolean)
    _musicMuted = muted
    _G.__MusicMuted = muted

    -- Mute / unmute all background tracks in SoundService & Workspace
    local function processSound(s: Instance)
        if s:IsA("Sound") then
            local sName = s.Name:lower()
            if sName == "lobbybgm" or sName:find("music") or sName:find("bgm") or sName:find("bg") or sName == "windambient" then
                if muted then
                    s.Volume = 0
                    if s.IsPlaying then s:Pause() end
                else
                    s.Volume = (GameConfig.AUDIO and GameConfig.AUDIO.BgMusic and GameConfig.AUDIO.BgMusic.Volume) or 0.25
                    if not s.IsPlaying then s:Play() end
                end
            end
        end
    end

    for _, s in ipairs(SoundService:GetChildren()) do processSound(s) end
    for _, s in ipairs(Workspace:GetChildren()) do processSound(s) end
    SignalBus:Fire("Settings_MusicToggled", not muted)
end

local function applySFXSetting(muted: boolean)
    _sfxMuted = muted
    _G.__SFXMuted = muted

    -- Mute / stop match SFX
    for _, s in ipairs(SoundService:GetChildren()) do
        if s:IsA("Sound") and s.Name:find("HCA_") and s.Name ~= "HCA_Ambient" then
            if muted then
                s.Volume = 0
                if s.IsPlaying then s:Stop() end
            else
                local cfgName = s.Name:gsub("HCA_", "")
                local cfg = GameConfig.MATCH_AUDIO and GameConfig.MATCH_AUDIO[cfgName]
                s.Volume = cfg and cfg.Volume or 0.5
            end
        end
    end
    SignalBus:Fire("Settings_SFXToggled", not muted)
end

local function applyLightingSetting(presetName: string)
    _currentLighting = presetName
    local preset = GameConfig.LIGHTING_PRESETS and GameConfig.LIGHTING_PRESETS[presetName]
    if not preset then return end

    local info = TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
    TweenService:Create(Lighting, info, {
        Ambient           = preset.Ambient,
        OutdoorAmbient    = preset.OutdoorAmbient,
        Brightness        = preset.Brightness,
        ClockTime         = preset.ClockTime,
        FogEnd            = preset.FogEnd,
        FogColor          = preset.FogColor,
        ColorShift_Top    = preset.ColorShift_Top,
        ColorShift_Bottom = preset.ColorShift_Bottom,
    }):Play()
end

local function applyVFXSetting(lowVFX: boolean)
    _lowVFXMode = lowVFX
    _G.__LowVFXMode = lowVFX

    -- Toggle non-essential cosmetic particle emitters in workspace
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("ParticleEmitter") then
            if obj.Name:find("Stardust") or obj.Name:find("Mote") or obj.Name:find("Cosmetic") then
                obj.Enabled = not lowVFX
            end
        end
    end
end

-- ─── UI Construction ──────────────────────────────────────────────────────────

local function buildScreen()
    if _screenGui then return end

    local sg = Instance.new("ScreenGui")
    sg.Name = "SettingsGui"
    sg.ResetOnSpawn = false
    sg.DisplayOrder = 50
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Enabled = false
    sg.Parent = PlayerGui
    _screenGui = sg

    -- Backdrop (Dim overlay - clicking outside closes)
    local backdrop = Instance.new("TextButton")
    backdrop.Name = "Backdrop"
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
    backdrop.BackgroundTransparency = 0.55
    backdrop.Text = ""
    backdrop.AutoButtonColor = false
    backdrop.BorderSizePixel = 0
    backdrop.ZIndex = 1
    backdrop.Parent = sg
    backdrop.Activated:Connect(function()
        SettingsUI.close()
    end)

    -- Main Container (ZIndex = 2)
    local main = frame(sg, "MainPanel", UDim2.new(0, 520, 0, 480), UDim2.new(0.5, -260, 0.5, -240), DARK, 0.04)
    main.Active = true
    main.ZIndex = 2
    corner(main, 18)
    stroke(main, GOLD, 2)
    _mainPanel = main

    -- Header
    label(main, "Title", "⚙  SETTINGS & PREFERENCES", UDim2.new(1, 0, 0, 42), UDim2.new(0, 0, 0, 14), GOLD, 20)

    -- Close Button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Size = UDim2.new(0, 36, 0, 36)
    closeBtn.Position = UDim2.new(1, -48, 0, 14)
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = GOLD
    closeBtn.TextSize = 20
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.BackgroundColor3 = Color3.fromRGB(30, 40, 70)
    closeBtn.BorderSizePixel = 0
    closeBtn.Parent = main
    corner(closeBtn, 18)
    closeBtn.Activated:Connect(function() SettingsUI.close() end)

    -- Scrolling / Content List
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "SettingsScroll"
    scroll.Size = UDim2.new(1, -36, 1, -120)
    scroll.Position = UDim2.new(0, 18, 0, 62)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = GOLD
    scroll.CanvasSize = UDim2.new(0, 0, 0, 360)
    scroll.Parent = main

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll

    local function makeSettingRow(title: string, icon: string, layoutOrder: number)
        local row = frame(scroll, "Row_" .. title:gsub(" ", ""), UDim2.new(1, -8, 0, 50), UDim2.new(), NAVY, 0.25)
        row.LayoutOrder = layoutOrder
        corner(row, 10)
        stroke(row, Color3.fromRGB(50, 70, 120), 1)

        label(row, "Lbl", icon .. "  " .. title, UDim2.new(0.55, 0, 1, 0), UDim2.new(0, 14, 0, 0), WHITE, 14, Enum.TextXAlignment.Left)

        local btn = Instance.new("TextButton")
        btn.Name = "ActionBtn"
        btn.Size = UDim2.new(0, 125, 0, 34)
        btn.Position = UDim2.new(1, -135, 0.5, -17)
        btn.TextColor3 = WHITE
        btn.TextSize = 13
        btn.Font = Enum.Font.GothamBold
        btn.BorderSizePixel = 0
        btn.Parent = row
        corner(btn, 8)
        return btn
    end

    -- 1. Music Setting Row
    local musicBtn = makeSettingRow("Background Music", "🎵", 1)
    local function updateMusicBtn()
        if _musicMuted then
            musicBtn.Text = "OFF 🔇"
            musicBtn.BackgroundColor3 = RED
        else
            musicBtn.Text = "ON 🔊"
            musicBtn.BackgroundColor3 = GREEN
        end
    end
    updateMusicBtn()
    musicBtn.Activated:Connect(function()
        applyMusicSetting(not _musicMuted)
        updateMusicBtn()
    end)

    -- 2. SFX Setting Row
    local sfxBtn = makeSettingRow("Sound Effects", "🔊", 2)
    local function updateSFXBtn()
        if _sfxMuted then
            sfxBtn.Text = "OFF 🔕"
            sfxBtn.BackgroundColor3 = RED
        else
            sfxBtn.Text = "ON 🔔"
            sfxBtn.BackgroundColor3 = GREEN
        end
    end
    updateSFXBtn()
    sfxBtn.Activated:Connect(function()
        applySFXSetting(not _sfxMuted)
        updateSFXBtn()
    end)

    -- 3. Arena Lighting Row (Interactive Cycle)
    local lightBtn = makeSettingRow("Arena Lighting", "☀️", 3)
    local function updateLightingBtn()
        local data = LIGHTING_DISPLAY[_currentLighting] or LIGHTING_DISPLAY.Day
        lightBtn.Text = data.Text
        lightBtn.BackgroundColor3 = data.Color:Lerp(DARK, 0.45)
        lightBtn.TextColor3 = data.Color
    end
    updateLightingBtn()
    lightBtn.Activated:Connect(function()
        local currentIdx = 1
        for i, opt in ipairs(LIGHTING_OPTIONS) do
            if opt == _currentLighting then currentIdx = i break end
        end
        local nextIdx = (currentIdx % #LIGHTING_OPTIONS) + 1
        applyLightingSetting(LIGHTING_OPTIONS[nextIdx])
        updateLightingBtn()
    end)

    -- 4. Match Camera & Shake FX
    local camBtn = makeSettingRow("Cinematic Cameras", "🎥", 4)
    local function updateCamBtn()
        if _cameraShakeOff then
            camBtn.Text = "STATIC 🚫"
            camBtn.BackgroundColor3 = Color3.fromRGB(90, 90, 110)
        else
            camBtn.Text = "DYNAMIC 🎥"
            camBtn.BackgroundColor3 = BLUE
        end
    end
    updateCamBtn()
    camBtn.Activated:Connect(function()
        _cameraShakeOff = not _cameraShakeOff
        _G.__CameraShakeDisabled = _cameraShakeOff
        updateCamBtn()
    end)

    -- 5. Particle Effects & Performance Mode
    local vfxBtn = makeSettingRow("Particle Effects", "✨", 5)
    local function updateVFXBtn()
        if _lowVFXMode then
            vfxBtn.Text = "LOW ⚡"
            vfxBtn.BackgroundColor3 = Color3.fromRGB(220, 140, 20)
        else
            vfxBtn.Text = "HIGH ✨"
            vfxBtn.BackgroundColor3 = GREEN
        end
    end
    updateVFXBtn()
    vfxBtn.Activated:Connect(function()
        applyVFXSetting(not _lowVFXMode)
        updateVFXBtn()
    end)

    -- 6. Match Commentary Ticker
    local commBtn = makeSettingRow("Commentary Ticker", "💬", 6)
    local function updateCommBtn()
        if _commentaryOff then
            commBtn.Text = "OFF 🔇"
            commBtn.BackgroundColor3 = RED
        else
            commBtn.Text = "ON 💬"
            commBtn.BackgroundColor3 = GREEN
        end
    end
    updateCommBtn()
    commBtn.Activated:Connect(function()
        _commentaryOff = not _commentaryOff
        _G.__CommentaryDisabled = _commentaryOff
        updateCommBtn()
    end)

    -- Bottom Bar: Reset Defaults & Version
    local bottomBar = frame(main, "BottomBar", UDim2.new(1, -36, 0, 42), UDim2.new(0, 18, 1, -52), Color3.new(0,0,0), 1)

    local resetBtn = Instance.new("TextButton")
    resetBtn.Name = "ResetBtn"
    resetBtn.Size = UDim2.new(0, 140, 0, 32)
    resetBtn.Position = UDim2.new(0, 0, 0.5, -16)
    resetBtn.Text = "↺ RESET DEFAULTS"
    resetBtn.TextColor3 = GREY
    resetBtn.TextSize = 11
    resetBtn.Font = Enum.Font.GothamBold
    resetBtn.BackgroundColor3 = Color3.fromRGB(35, 42, 65)
    resetBtn.BorderSizePixel = 0
    resetBtn.Parent = bottomBar
    corner(resetBtn, 6)

    resetBtn.Activated:Connect(function()
        applyMusicSetting(false)
        applySFXSetting(false)
        applyLightingSetting("Day")
        _cameraShakeOff = false; _G.__CameraShakeDisabled = false
        applyVFXSetting(false)
        _commentaryOff = false; _G.__CommentaryDisabled = false

        updateMusicBtn()
        updateSFXBtn()
        updateLightingBtn()
        updateCamBtn()
        updateVFXBtn()
        updateCommBtn()
    end)

    label(bottomBar, "VerLabel", "Hand Cricket Arena • v1.0.0", UDim2.new(0.6, 0, 1, 0), UDim2.new(0.4, 0, 0, 0), GREY, 11, Enum.TextXAlignment.Right)
end

-- ─── Public API ───────────────────────────────────────────────────────────────

function SettingsUI.init()
    if _initialized then return end
    _initialized = true
    buildScreen()

    SignalBus:Connect("OpenSettingsUI", function()
        SettingsUI.open()
    end)
    pcall(function()
        if Enums and Enums.Signal and Enums.Signal.OpenSettingsUI then
            SignalBus:Connect(Enums.Signal.OpenSettingsUI, function()
                SettingsUI.open()
            end)
        end
    end)

    print("[SettingsUI] Initialized with full interactive audio, lighting, and camera preference suite.")
end

function SettingsUI.open()
    buildScreen()
    if not _screenGui or not _mainPanel then return end
    _screenGui.Enabled = true

    local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
    if backdrop then
        backdrop.BackgroundTransparency = 1
        TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 0.55 }, 0.25)
    end

    _mainPanel.Size = UDim2.new(0, 460, 0, 420)
    _mainPanel.Position = UDim2.new(0.5, -230, 0.5, -210)
    _mainPanel.BackgroundTransparency = 0.05
    TweenUtil.play(_mainPanel, "Spring", {
        Size = UDim2.new(0, 520, 0, 480),
        Position = UDim2.new(0.5, -260, 0.5, -240),
    }, 0.35)
end

function SettingsUI.close()
    if _screenGui and _mainPanel then
        local backdrop = _screenGui:FindFirstChild("Backdrop") :: TextButton?
        if backdrop then
            TweenUtil.play(backdrop, "Smooth", { BackgroundTransparency = 1 }, 0.2)
        end
        TweenUtil.play(_mainPanel, "Smooth", {
            Size = UDim2.new(0, 460, 0, 420),
            Position = UDim2.new(0.5, -230, 0.5, -210),
            BackgroundTransparency = 0.8,
        }, 0.2)
        task.delay(0.2, function()
            if _screenGui then _screenGui.Enabled = false end
        end)
    end
end

return SettingsUI
