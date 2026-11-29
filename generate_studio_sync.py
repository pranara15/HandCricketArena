import os
import json

base_dir = r'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena'

files_to_sync = [
    r'StarterPlayer\StarterPlayerScripts\Controllers\CosmeticPreviewController.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\InventoryUI.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\ShopUI.lua',
    r'StarterPlayer\StarterPlayerScripts\Systems\NetworkManager.lua',
    r'StarterPlayer\StarterPlayerScripts\UI\SettingsUI.lua',
    r'StarterPlayer\StarterPlayerScripts\Systems\AnimationController.lua',
    r'StarterPlayer\StarterPlayerScripts\Systems\SoundSystem.lua',
    r'ReplicatedStorage\Shared\Utilities\SoundUtil.lua',
    r'ServerScriptService\Managers\ShopManager.server.lua',
    r'ServerScriptService\Managers\InventoryManager.server.lua',
    r'ReplicatedStorage\Shared\Config\GameConfig.lua',
    r'ServerScriptService\Managers\ProfileManager.server.lua',
]

def make_sync_lua(rel_path):
    full_path = os.path.join(base_dir, rel_path)
    with open(full_path, 'r', encoding='utf-8') as f:
        src = f.read()
    
    parts = rel_path.split(os.sep)
    if parts[0] == 'ReplicatedStorage':
        root_expr = 'game:GetService("ReplicatedStorage")'
    elif parts[0] == 'ServerScriptService':
        root_expr = 'game:GetService("ServerScriptService")'
    elif parts[0] == 'StarterPlayer':
        root_expr = 'game:GetService("StarterPlayer")'
    else:
        root_expr = 'game:GetService("Workspace")'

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

    src_json = json.dumps(src)

    folder_table_str = "{" + ", ".join(f'"{f}"' for f in folder_steps) + "}"

    code = f'''local root = {root_expr}
local folders = {folder_table_str}
local curr = root
for _, fName in ipairs(folders) do
    local f = curr:FindFirstChild(fName)
    if not f then
        f = Instance.new("Folder")
        f.Name = fName
        f.Parent = curr
    end
    curr = f
end

local targetName = "{base_name}"
local className = "{class_name}"
local obj = curr:FindFirstChild(targetName)
if not obj then
    obj = Instance.new(className)
    obj.Name = targetName
    obj.Parent = curr
end

local src = game:GetService("HttpService"):JSONDecode({src_json})
obj.Source = src
return "[SYNC OK] " .. obj:GetFullName()
'''
    return code

if __name__ == '__main__':
    for f in files_to_sync:
        code = make_sync_lua(f)
        out_name = "sync_" + os.path.basename(f).replace(".", "_") + ".luau"
        with open(out_name, 'w', encoding='utf-8') as out:
            out.write(code)
    print("Individual sync files generated.")
