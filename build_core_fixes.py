import os
import json

base_dir = r'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena'

core_files = [
    r'ReplicatedStorage\Shared\Constants\Enums.lua',
    r'ReplicatedStorage\Shared\Config\GameConfig.lua',
    r'ReplicatedStorage\Shared\Utilities\SoundUtil.lua',
    r'ServerScriptService\Services\RemoteService.server.lua',
    r'ServerScriptService\Services\MatchmakingService.server.lua',
    r'ServerScriptService\Services\TeleportManager.server.lua',
    r'ServerScriptService\Managers\MatchManager.server.lua',
    r'ServerScriptService\Managers\QueueManager.server.lua',
    r'ServerScriptService\Managers\LobbyManager.server.lua',
    r'ServerScriptService\Managers\CricketGameplayService.server.lua',
    r'ServerScriptService\Managers\CosmeticApplierManager.server.lua',
    r'ServerScriptService\Managers\ShopManager.server.lua',
    r'ServerScriptService\Managers\EconomyManager.server.lua',
    r'ServerScriptService\Managers\MonetizationManager.server.lua',
    r'ServerScriptService\Managers\InventoryManager.server.lua',
    r'ServerScriptService\Managers\ProfileManager.server.lua',
    r'ServerScriptService\Managers\RewardManager.server.lua',
    r'ServerScriptService\Managers\RankedManager.server.lua',
    r'ServerScriptService\Managers\TeamManager.server.lua',
    r'ServerScriptService\Managers\ClubManager.server.lua',
    r'ServerScriptService\Managers\EventManager.server.lua',
    r'ServerScriptService\Managers\GlobalLeaderboardManager.server.lua',
    r'ServerScriptService\Managers\AnnouncementManager.server.lua',
    r'ServerScriptService\Managers\SpectatorManager.server.lua',
    r'ServerScriptService\Managers\LiveMatchFeedManager.server.lua',
    r'ServerScriptService\Managers\EnvironmentManager.server.lua',
    r'ServerScriptService\Builders\StadiumBuilder.lua',
    r'ServerScriptService\Builders\SpawnAreaBuilder.lua',
    r'ServerScriptService\Builders\CentralPlazaBuilder.lua',
    r'ServerScriptService\Managers\LeaderboardManager.server.lua',
    r'ServerScriptService\Managers\MissionManager.server.lua',
    r'StarterPlayer\StarterPlayerScripts\Systems\NetworkManager.lua',
    r'StarterPlayer\StarterPlayerScripts\Systems\AnimationController.lua',
    r'StarterPlayer\StarterPlayerScripts\Systems\SoundSystem.lua',
    r'StarterPlayer\StarterPlayerScripts\Controllers\CameraController.lua',
    r'StarterPlayer\StarterPlayerScripts\Controllers\CosmeticPreviewController.lua',
    r'StarterPlayer\StarterPlayerScripts\Controllers\MatchCameraController.lua',
    r'StarterPlayer\StarterPlayerScripts\Controllers\MatchController.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\InventoryUI.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\ShopUI.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\RobuxShopUI.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\LobbyGUI.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\SocialHUDExtension.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\MatchHUDController.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\SettingsUI.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\DailyRewardUI.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\HUDController.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\QueueUIController.lua',
]

def generate():
    lines = [
        '-- Hand Cricket Arena Comprehensive Sync Bundle',
        'local HttpService = game:GetService("HttpService")',
        'local ReplicatedStorage = game:GetService("ReplicatedStorage")',
        'local updated = 0',
        'local errors = {}',
        '',
        'local function getOrCreate(parent, name, className)',
        '    local obj = parent:FindFirstChild(name)',
        '    if not obj then',
        '        obj = Instance.new(className)',
        '        obj.Name = name',
        '        obj.Parent = parent',
        '    end',
        '    return obj',
        'end',
        '',
        '-- Ensure Remotes folder hierarchy exists immediately',
        'local remotesFolder = getOrCreate(ReplicatedStorage, "Remotes", "Folder")',
        'local eventsFolder  = getOrCreate(remotesFolder, "Events", "Folder")',
        'local funcsFolder   = getOrCreate(remotesFolder, "Functions", "Folder")',
        ''
    ]

    for rel_path in core_files:
        full_path = os.path.join(base_dir, rel_path)
        if not os.path.exists(full_path):
            continue

        parts = rel_path.split(os.sep)
        root_service = parts[0]
        folder_steps = parts[1:-1]
        filename = parts[-1]

        if filename.endswith('.server.lua'):
            base_name = filename[:-11]
            class_name = 'Script'
        elif filename.endswith('.client.lua'):
            base_name = filename[:-11]
            class_name = 'LocalScript'
        elif filename.endswith('.lua'):
            base_name = filename[:-4]
            class_name = 'ModuleScript'
        else:
            base_name = filename
            class_name = 'ModuleScript'

        with open(full_path, 'r', encoding='utf-8') as fp:
            source_code = fp.read()

        src_json = json.dumps(source_code)
        folder_arr = "{" + ", ".join(f'"{f}"' for f in folder_steps) + "}"

        lines.append('do')
        lines.append('    local ok, err = pcall(function()')
        lines.append(f'        local root = game:GetService("{root_service}")')
        lines.append(f'        local folders = {folder_arr}')
        lines.append('        local curr = root')
        lines.append('        for _, fName in ipairs(folders) do')
        lines.append('            curr = getOrCreate(curr, fName, "Folder")')
        lines.append('        end')
        lines.append(f'        local scriptObj = getOrCreate(curr, "{base_name}", "{class_name}")')
        lines.append(f'        scriptObj.Source = HttpService:JSONDecode({json.dumps(src_json)})')
        lines.append('        updated = updated + 1')
        lines.append(f'        print("  ✓ Synced {base_name} ({class_name})")')
        lines.append('    end)')
        lines.append('    if not ok then')
        lines.append(f'        table.insert(errors, "{base_name}: " .. tostring(err))')
        lines.append('    end')
        lines.append('end')
        lines.append('')

    lines.append('do')
    lines.append('    local ok, err = pcall(function()')
    lines.append('        local EnumsMod = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Constants"):WaitForChild("Enums"))')
    lines.append('        local rf = getOrCreate(ReplicatedStorage, "Remotes", "Folder")')
    lines.append('        local ef = getOrCreate(rf, "Events", "Folder")')
    lines.append('        local ff = getOrCreate(rf, "Functions", "Folder")')
    lines.append('        for _, name in pairs(EnumsMod.RemoteEvent or {}) do')
    lines.append('            getOrCreate(ef, name, "RemoteEvent")')
    lines.append('        end')
    lines.append('        for _, name in pairs(EnumsMod.RemoteFunction or {}) do')
    lines.append('            getOrCreate(ff, name, "RemoteFunction")')
    lines.append('        end')
    lines.append('        print("  ✓ Instantiated all RemoteEvents and RemoteFunctions.")')
    lines.append('    end)')
    lines.append('    if not ok then warn("[SyncCore Remotes Warning] " .. tostring(err)) end')
    lines.append('end')
    lines.append('do')
    lines.append('    local ok, err = pcall(function()')
    lines.append('        local Players = game:GetService("Players")')
    lines.append('        for _, p in ipairs(Players:GetPlayers()) do')
    lines.append('            local pg = p:FindFirstChild("PlayerGui")')
    lines.append('            if pg then')
    lines.append('                local hud = pg:FindFirstChild("LobbyHUD")')
    lines.append('                if hud then hud:Destroy() end')
    lines.append('                local social = pg:FindFirstChild("SocialHUD")')
    lines.append('                if social then social:Destroy() end')
    lines.append('            end')
    lines.append('        end')
    lines.append('        print("  ✓ Cleared live PlayerGuis so fresh UI reloads immediately.")')
    lines.append('    end)')
    lines.append('end')
    lines.append('do')
    lines.append('    local ok, err = pcall(function()')
    lines.append('        local Lighting = game:GetService("Lighting")')
    lines.append('        Lighting.ClockTime = 14.5')
    lines.append('        Lighting.Brightness = 1.4')
    lines.append('        Lighting.Ambient = Color3.fromRGB(65, 70, 80)')
    lines.append('        Lighting.OutdoorAmbient = Color3.fromRGB(115, 125, 140)')
    lines.append('        Lighting.ColorShift_Top = Color3.fromRGB(255, 250, 240)')
    lines.append('        Lighting.ColorShift_Bottom = Color3.fromRGB(180, 190, 205)')
    lines.append('        Lighting.EnvironmentSpecularScale = 0.2')
    lines.append('        Lighting.EnvironmentDiffuseScale = 0.5')
    lines.append('        Lighting.ExposureCompensation = 0.0')
    lines.append('        Lighting.GlobalShadows = true')
    lines.append('        Lighting.ShadowSoftness = 0.4')
    lines.append('        for _, child in ipairs(Lighting:GetChildren()) do')
    lines.append('            if child:IsA("PostEffect") or child:IsA("Sky") or child:IsA("Atmosphere") then')
    lines.append('                child:Destroy()')
    lines.append('            end')
    lines.append('        end')
    lines.append('        local cc = Instance.new("ColorCorrectionEffect")')
    lines.append('        cc.Name = "MainColorCorrection"')
    lines.append('        cc.Brightness = 0.0')
    lines.append('        cc.Contrast = 0.04')
    lines.append('        cc.Saturation = 0.08')
    lines.append('        cc.TintColor = Color3.fromRGB(255, 252, 248)')
    lines.append('        cc.Parent = Lighting')
    lines.append('        local bloom = Instance.new("BloomEffect")')
    lines.append('        bloom.Name = "MainBloom"')
    lines.append('        bloom.Intensity = 0.08')
    lines.append('        bloom.Size = 12')
    lines.append('        bloom.Threshold = 2.2')
    lines.append('        bloom.Parent = Lighting')
    lines.append('        local sunRays = Instance.new("SunRaysEffect")')
    lines.append('        sunRays.Name = "MainSunRays"')
    lines.append('        sunRays.Intensity = 0.02')
    lines.append('        sunRays.Spread = 0.4')
    lines.append('        sunRays.Parent = Lighting')
    lines.append('        local atmosphere = Instance.new("Atmosphere")')
    lines.append('        atmosphere.Name = "MainAtmosphere"')
    lines.append('        atmosphere.Density = 0.24')
    lines.append('        atmosphere.Offset = 0.25')
    lines.append('        atmosphere.Color = Color3.fromRGB(195, 215, 245)')
    lines.append('        atmosphere.Decay = Color3.fromRGB(100, 135, 190)')
    lines.append('        atmosphere.Glare = 0.0')
    lines.append('        atmosphere.Haze = 0.04')
    lines.append('        atmosphere.Parent = Lighting')
    lines.append('        local sky = Instance.new("Sky")')
    lines.append('        sky.Name = "MainSky"')
    lines.append('        sky.SkyboxBk = "rbxassetid://6444884337"')
    lines.append('        sky.SkyboxDn = "rbxassetid://6444884337"')
    lines.append('        sky.SkyboxFt = "rbxassetid://6444884337"')
    lines.append('        sky.SkyboxLf = "rbxassetid://6444884337"')
    lines.append('        sky.SkyboxRt = "rbxassetid://6444884337"')
    lines.append('        sky.SkyboxUp = "rbxassetid://6444884337"')
    lines.append('        sky.Parent = Lighting')
    lines.append('        print("  ✓ Calibrated Lighting and PostEffects for Studio & Game.")')
    lines.append('    end)')
    lines.append('    if not ok then warn("[SyncCore Lighting Warning] " .. tostring(err)) end')
    lines.append('end')
    lines.append('')
    lines.append('print(string.format("══════════════════════════════════════════════════"))')
    lines.append('print(string.format("[SyncCore] Finished! Successfully synced %d scripts. Errors: %d", updated, #errors))')
    lines.append('for _, e in ipairs(errors) do warn("[SyncCore Error] " .. e) end')
    lines.append('print(string.format("══════════════════════════════════════════════════"))')

    out_path = os.path.join(base_dir, 'sync_core_fixes.lua')
    with open(out_path, 'w', encoding='utf-8') as out:
        out.write('\n'.join(lines))
    print(f'sync_core_fixes.lua generated ({len(lines)} lines).')

if __name__ == '__main__':
    generate()
