# Phase 6.5 Production Checklist
> **Project:** Hand Cricket Arena — Phase 6.5: Real Monetization Deployment  
> **Status:** Pre-Launch / Pending Creator Dashboard Actions

---

## Deployment Status

| Item | Status | Notes |
| :--- | :---: | :--- |
| **Experience Published** | ❓ UNKNOWN | Must be published to Roblox before Developer Products / Gamepasses can be created on the Creator Dashboard |
| **Developer Products Created** | ⚠️ PARTIAL | 4 Coin Bundle products created. 10 products still MISSING. |
| **Gamepasses Created** | ⚠️ PARTIAL | VIP Arena Pass created. 2 passes (Coin Booster, XP Booster) still MISSING. |
| **Real Product IDs Entered** | ⚠️ PARTIAL | Coin Bundle IDs and VIP Arena Pass ID entered. See full table below. |
| **Placeholder IDs Remaining** | ✅ ADDRESSED | All remaining placeholders annotated as `MISSING_REAL_ID` sentinel — will be skipped by MonetizationManager automatically, will not prompt purchases. |
| **Receipt Handler Verified** | ✅ YES | Single `MarketplaceService.ProcessReceipt` in `MonetizationManager.server.lua`. No second handler. |
| **Duplicate Receipt Protection** | ✅ YES | 2-layer: session cache + `"ProcessedReceipts_v1"` DataStore. |
| **Coin Purchase Tested** | ⚠️ STUDIO ONLY | Can be tested in Studio after enabling API Services. Full receipt test requires published experience. |
| **Cosmetic Purchase Tested** | ❌ NOT READY | All cosmetic ProductIds are MISSING_REAL_ID — prompts are blocked by MonetizationManager. |
| **Bundle Purchase Tested** | ❌ NOT READY | All bundle ProductIds are MISSING_REAL_ID — prompts are blocked by MonetizationManager. |
| **Gamepass (VIP) Tested** | ⚠️ STUDIO ONLY | VIP Arena Pass PassId = 3709223169 is real. Full in-experience test requires published experience. |
| **Coin Booster Tested** | ❌ NOT READY | MISSING_REAL_ID — pass check skipped by MonetizationManager. Multiplier disabled via `BOOSTERS_ENABLED = false`. |
| **XP Booster Tested** | ❌ NOT READY | MISSING_REAL_ID — pass check skipped by MonetizationManager. Multiplier disabled via `BOOSTERS_ENABLED = false`. |
| **Cancellation Tested** | ⚠️ STUDIO ONLY | Architecture ensures no grant on cancellation; full dialog test requires published experience. |
| **Persistence Tested** | ⚠️ STUDIO ONLY | DataStore reconciliation verified by code review. Requires API Services enabled in Studio settings. |
| **Rejoin Tested** | ⚠️ STUDIO ONLY | Profile reconciliation and `applyGamepassPerks` re-run on `PlayerAdded` verified by code review. |
| **Production Test Completed** | ❌ NO | Cannot test real Robux transactions in current environment. Requires published experience + real purchases. |

---

## Entered Real Creator Dashboard IDs

### Developer Products (Coin Bundles) ✅
| Product Name | ProductId | Status |
| :--- | :--- | :---: |
| Starter Pack (1,500 Coins) | `3709221914` | ✅ REAL |
| Player Pack (4,500 Coins) | `3709222205` | ✅ REAL |
| Champion Pack (12,000 Coins) | `3709222367` | ✅ REAL |
| Legend Bundle (30,000 Coins) | `3709222558` | ✅ REAL |

### Gamepasses ✅ / ⚠️
| Pass Name | PassId | Status |
| :--- | :--- | :---: |
| VIP Arena Pass | `3709223169` | ✅ REAL |
| Coin Booster | `MISSING_REAL_ID` | ⚠️ MISSING |
| XP Booster | `MISSING_REAL_ID` | ⚠️ MISSING |

---

## Remaining Creator Dashboard Actions Required

These products must be created at [create.roblox.com](https://create.roblox.com/dashboard/creations) → *Your Experience* → *Associated Items* before they can be purchased in-game.

### Developer Products Still Needed
| # | Internal Name | Creator Dashboard Display Name | Suggested Price |
| :--- | :--- | :--- | :---: |
| 1 | `bat_diamond_elite` | Diamond Elite Bat | 350 R$ |
| 2 | `bat_cosmic_legend` | Cosmic Legend Bat | 500 R$ |
| 3 | `ball_neon_prism` | Neon Prism Ball | 250 R$ |
| 4 | `celeb_confetti_blast` | Confetti Blast | 200 R$ |
| 5 | `plate_vip_crown` | VIP Crown Frame | 150 R$ |
| 6 | `title_arena_vip` | Arena VIP Title | 100 R$ |
| 7 | `theme_cosmic_stadium` | Cosmic Stadium Theme | 450 R$ |
| 8 | `bundle_champion` | Champion Grand Bundle | 799 R$ |
| 9 | `bundle_starter_power` | Starter Power Pack | 149 R$ |
| 10 | `bundle_all_star_fx` | All-Star FX Bundle | 499 R$ |

### Gamepasses Still Needed
| # | Internal Perk | Creator Dashboard Display Name | Suggested Price |
| :--- | :--- | :--- | :---: |
| 1 | `CoinBoost` | Coin Booster | 199 R$ |
| 2 | `XPBoost` | XP Booster | 199 R$ |

### After Creating Each Product
1. Copy the generated numeric ID from the Creator Dashboard.
2. Paste it into [`GameConfig.lua`](file:///C:/Users/Pranav%20Ram/.gemini/antigravity-ide/scratch/HandCricketArena/ReplicatedStorage/Shared/Config/GameConfig.lua) replacing `MISSING_REAL_ID` for that product.
3. After entering all Coin Booster and XP Booster PassIds, set `BOOSTERS_ENABLED = true` in the same file.

---

## Outstanding Issues

1. **10 of 14 Developer Product IDs are MISSING** — Robux cosmetics, premium bundles, and two booster gamepasses cannot be purchased until created.
2. **`GetRobuxCatalog` and `GetVIPStatus` were missing from `Enums.RemoteFunction`** — **FIXED** in this phase. The MonetizationManager's `wireRemotes()` function references these by name; without them in Enums, the server would have waited indefinitely at startup.
3. **Coin/XP Booster multiplier was unguarded** — **FIXED**. `BOOSTERS_ENABLED = false` now gates the multiplier in `RewardManager`. Multiplier cannot fire even if MonetizationManager incorrectly returns a non-1.0 value.
4. **Must enable Studio API Services** — *Game Settings → Security → "Enable Studio Access to API Services"* must be ON to test DataStore-backed receipt idempotency and player profiles in Studio.
5. **Published experience required for real transaction testing** — No real Robux purchase flow can be validated locally. The experience must be published and then tested in a live Roblox client session.
