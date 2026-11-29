import json

with open(r'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena\luau_sync_commands.json', 'r', encoding='utf-8') as f:
    cmds = json.load(f)

for idx, (target, code) in enumerate(cmds.items(), 1):
    filename = f'sync_step_{idx}.lua'
    with open(rf'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena\{filename}', 'w', encoding='utf-8') as out:
        out.write(code)
    print(f'{filename}: {target}')
