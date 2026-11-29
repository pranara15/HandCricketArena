import json

with open(r'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena\sync_payload.json', 'r', encoding='utf-8') as f:
    data = json.load(f)

scripts_code = {}
for target, source in data.items():
    json_str = json.dumps({"source": source})
    code_lines = [
        'local HttpService = game:GetService("HttpService")',
        'local ok, err = pcall(function()',
        f'    local target = {target}',
        f'    local payload = HttpService:JSONDecode({json.dumps(json_str)})',
        '    target.Source = payload.source',
        'end)',
        'if not ok then return "ERROR: " .. tostring(err) end',
        'return "OK"'
    ]
    scripts_code[target] = '\n'.join(code_lines)

with open(r'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena\luau_sync_commands.json', 'w', encoding='utf-8') as out:
    json.dump(scripts_code, out, indent=2)

print('Generated', len(scripts_code), 'Luau sync commands.')
