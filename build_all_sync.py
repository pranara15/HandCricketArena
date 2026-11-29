import json

with open(r'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena\sync_payload.json', 'r', encoding='utf-8') as f:
    data = json.load(f)

lines = [
    'local HttpService = game:GetService("HttpService")',
    'local results = {}'
]

for target, source in data.items():
    json_str = json.dumps({"source": source})
    lines.append('do')
    lines.append('    local ok, err = pcall(function()')
    lines.append(f'        local target = {target}')
    lines.append(f'        local payload = HttpService:JSONDecode({json.dumps(json_str)})')
    lines.append('        target.Source = payload.source')
    lines.append('    end)')
    lines.append(f'    results["{target}"] = ok and "OK" or tostring(err)')
    lines.append('end')

lines.append('return HttpService:JSONEncode(results)')

combined_luau = '\n'.join(lines)

with open(r'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena\combined_sync.lua', 'w', encoding='utf-8') as out:
    out.write(combined_luau)

print('Combined sync script written:', len(combined_luau), 'bytes')
