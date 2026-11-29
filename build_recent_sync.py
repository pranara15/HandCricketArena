import os
import json

base_dir = r'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena'
recent_files = [
    r'ServerScriptService\Builders\BoundaryDomeBuilder.lua',
    r'ServerScriptService\Managers\EnvironmentManager.server.lua',
    r'ServerScriptService\Builders\LobbyIslandBuilder.lua',
    r'ServerScriptService\Builders\CentralPlazaBuilder.lua',
    r'ServerScriptService\Builders\SpawnAreaBuilder.lua',
    r'ServerScriptService\Builders\QueueAreaBuilder.lua',
    r'ServerScriptService\Builders\SocialAreaBuilder.lua',
    r'ServerScriptService\Builders\PracticeAreaBuilder.lua',
    r'ServerScriptService\Builders\ShopAreaBuilder.lua',
    r'ServerScriptService\Builders\LuckySpinAreaBuilder.lua',
    r'ServerScriptService\Builders\TournamentGateBuilder.lua',
    r'ServerScriptService\Builders\DecorationBuilder.lua',
    r'ServerScriptService\Builders\StadiumBuilder.lua',
    r'ServerScriptService\Managers\CosmeticApplierManager.server.lua',
    r'ServerScriptService\Managers\LobbyManager.server.lua',
    r'ReplicatedStorage\Shared\Config\GameConfig.lua',
    r'ServerScriptService\Managers\InventoryManager.server.lua',
    r'ServerScriptService\Managers\ShopManager.server.lua',
    r'ServerScriptService\Managers\MonetizationManager.server.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\LobbyGUI.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\SocialHUDExtension.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\InventoryUI.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\RobuxShopUI.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\ShopUI.lua',
    r'StarterPlayer\StarterPlayerScripts\Controllers\CosmeticPreviewController.lua',
    r'StarterPlayer\StarterPlayerScripts\Controllers\LobbyController.client.lua',
    r'StarterPlayer\StarterPlayerScripts\Controllers\MatchCameraController.lua',
    r'StarterPlayer\StarterPlayerScripts\Controllers\MatchController.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\MatchHUDController.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\HUDController.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\MatchRewardUI.lua',
    r'ServerScriptService\Managers\RewardManager.server.lua',
    r'StarterPlayer\StarterPlayerScripts\Controllers\InteractionController.lua',
    r'ServerScriptService\Managers\PlayerStateManager.server.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\SettingsUI.lua',
    r'ReplicatedStorage\Shared\Utilities\SoundUtil.lua',
    r'StarterPlayer\StarterPlayerScripts\Systems\SoundSystem.lua',
    r'StarterPlayer\StarterPlayerScripts\Systems\AnimationController.lua',
    r'StarterPlayer\StarterPlayerScripts\Systems\NetworkManager.lua',
]

lines = [
    'local HttpService = game:GetService("HttpService")',
    'local updated = 0',
    'local errors = {}'
]

for rel_path in recent_files:
    full_path = os.path.join(base_dir, rel_path)
    if not os.path.exists(full_path):
        continue
    parts = rel_path.split(os.sep)
    if parts[0] == 'ReplicatedStorage':
        target_str = 'game:GetService("ReplicatedStorage")'
    elif parts[0] == 'ServerScriptService':
        target_str = 'game:GetService("ServerScriptService")'
    elif parts[0] == 'StarterPlayer':
        target_str = 'game:GetService("StarterPlayer")'
    else:
        continue
        
    for p in parts[1:]:
        name = os.path.splitext(p)[0]
        if name.endswith('.server') or name.endswith('.client'):
            name = os.path.splitext(name)[0]
        target_str += f':WaitForChild("{name}")'
        
    with open(full_path, 'r', encoding='utf-8') as fp:
        source_code = fp.read()
        
    json_str = json.dumps({"source": source_code})
    lines.append('do')
    lines.append('    local ok, err = pcall(function()')
    lines.append(f'        local target = {target_str}')
    lines.append(f'        local payload = HttpService:JSONDecode({json.dumps(json_str)})')
    lines.append('        target.Source = payload.source')
    lines.append('        updated = updated + 1')
    lines.append('    end)')
    lines.append('    if not ok then')
    lines.append(f'        table.insert(errors, "{parts[-1]}: " .. tostring(err))')
    lines.append('    end')
    lines.append('end')

lines.append('print(string.format("[SyncFixes] Successfully synced %d scripts! Errors: %d", updated, #errors))')
lines.append('for _, e in ipairs(errors) do warn("[SyncFixes Error] " .. e) end')

with open(os.path.join(base_dir, 'sync_recent_fixes.lua'), 'w', encoding='utf-8') as out:
    out.write('\n'.join(lines))

print('sync_recent_fixes.lua generated successfully.')
