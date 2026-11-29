import os
import json

base_dir = r'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena'
payload = {}

for root, dirs, files in os.walk(base_dir):
    for f in files:
        if f.endswith('.lua') and not f.startswith('sync_') and not f.startswith('batch') and not f.startswith('combined_') and not f.startswith('scratch_'):
            full_path = os.path.join(root, f)
            rel_path = os.path.relpath(full_path, base_dir)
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
                payload[target_str] = fp.read()

with open(os.path.join(base_dir, 'sync_payload.json'), 'w', encoding='utf-8') as fp:
    json.dump(payload, fp, indent=2)

print('Updated sync_payload.json with', len(payload), 'scripts.')
