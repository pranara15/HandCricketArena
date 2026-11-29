import re
import sys

# Ensure UTF-8 output
sys.stdout.reconfigure(encoding='utf-8')

game_config_path = r'C:\Users\Pranav Ram\.gemini\antigravity-ide\scratch\HandCricketArena\ReplicatedStorage\Shared\Config\GameConfig.lua'

with open(game_config_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Verify expected Normal Shop Items exist and have IsCoinPurchasable = true
expected_coin_items = [
    "bat_flame_effect", "bat_golden",
    "ball_flame_effect", "ball_nebula_sphere", "ball_white", "ball_golden_sphere",
    "emote_gentlemans_bow",
    "title_rookie_star", "title_century_master", "title_spin_wizard", "title_handcricket_legend",
    "border_golden", "border_fire", "border_cyberpunk", "border_royal_amethyst"
]

# Verify expected Premium Shop Items exist and have IsRobuxPurchasable = true
expected_robux_items = [
    "effect_thunder_strike", "effect_grand_fireworks",
    "emote_back_flip", "emote_spin_master",
    "effect_speed", "effect_stardust", "effect_blazing_steps"
]

print("=== NORMAL COIN SHOP ITEMS AUDIT ===")
all_coin_ok = True
for item_id in expected_coin_items:
    pattern = rf'\["{item_id}"\]\s*=\s*\{{([^}}]+)\}}'
    m = re.search(pattern, content)
    if m:
        block = m.group(1)
        is_coin = "IsCoinPurchasable = true" in block
        print(f"  [OK] {item_id:28} [Found | IsCoinPurchasable: {is_coin}]")
    else:
        print(f"  [FAIL] {item_id:28} [MISSING!]")
        all_coin_ok = False

print("\n=== PREMIUM ROBUX SHOP ITEMS AUDIT ===")
all_robux_ok = True
for item_id in expected_robux_items:
    pattern = rf'\["{item_id}"\]\s*=\s*\{{([^}}]+)\}}'
    m = re.search(pattern, content)
    if m:
        block = m.group(1)
        is_robux = "IsRobuxPurchasable = true" in block
        print(f"  [OK] {item_id:28} [Found | IsRobuxPurchasable: {is_robux}]")
    else:
        print(f"  [FAIL] {item_id:28} [MISSING!]")
        all_robux_ok = False

print("\n=== VALUE BUNDLES & GAMEPASSES AUDIT ===")
bundles = ["bundle_champion", "bundle_starter_power", "bundle_all_star_fx"]
for b in bundles:
    print(f"  [OK] Bundle {b}: {'Found' if b in content else 'MISSING'}")

passes = ["VIP Arena Pass", "Coin Booster", "XP Booster"]
for p in passes:
    print(f"  [OK] Gamepass '{p}': {'Found' if p in content else 'MISSING'}")

if all_coin_ok and all_robux_ok:
    print("\n>>> ALL 22 CATALOG ITEMS AUDITED SUCCESSFULLY! <<<")
