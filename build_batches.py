import json

with open(r'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena\sync_payload.json', 'r', encoding='utf-8') as f:
    data = json.load(f)

items = list(data.items())

batches = [
    items[0:3],
    items[3:8],
    items[8:13]
]

for i, b in enumerate(batches, 1):
    lines = [
        'local HttpService = game:GetService("HttpService")',
        'local results = {}'
    ]
    for target, source in b:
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
    
    with open(rf'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena\batch_{i}.lua', 'w', encoding='utf-8') as out:
        out.write('\n'.join(lines))
    print(f'Batch {i} written ({len(b)} scripts)')
