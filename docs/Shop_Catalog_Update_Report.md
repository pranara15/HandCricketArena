# Hand Cricket Arena — Shop Catalog Update Report

**Generated:** August 26, 2026  
**Status:** ALL SYSTEMS PASS / READY FOR PRODUCTION

---

## 1. Summary of Changes

The cosmetic shop system for **Hand Cricket Arena** has been updated to align with the required catalog specifications. All legacy systems, existing player inventory records, GamePasses, and Value Bundles have been preserved, while player-facing catalogs in both the normal Coin Shop and the Premium Robux Shop have been replaced with the exact requested items.

---

## 2. Old Products Removed From Normal Shop (Purchase Catalog)

The following products have been removed from the player-facing Coin Shop for new purchases. Their definitions remain in `GameConfig.COSMETIC_CATALOG` (`IsCoinPurchasable = false`, `IsLegacy = true`) so that players who already own them retain full inventory and equip access:

* **Bats:** `bat_classic_willow`, `bat_golden_starter`, `bat_neon_blaster`, `bat_fire_striker`, `bat_cyber_katana`
* **Balls:** `ball_red_classic`, `ball_white_leather`, `ball_golden_globe`, `ball_fireball`, `ball_cosmic_nebula`
* **Emotes:** `emote_wave`, `emote_bat_tap`, `emote_finger_spin`, `emote_victory_bow`
* **Titles:** `title_rookie`, `title_century_master`, `title_spin_wizard`, `title_hand_cricket_legend`
* **Nameplates/Frames:** `plate_gold_frame`, `plate_neon_cyber`, `plate_royal_amethyst`, `plate_neon_hexagon`
* **All Normal Shop Effects (Celebrations & Lobby Effects):** `celeb_backflip`, `celeb_fireworks`, `celeb_thunder_strike`, `effect_sparkle_aura`, `effect_fire_trail`, `effect_golden_dust`

---

## 3. New Normal Coin Shop Products

| Product Name | ItemId | Category | Rarity | Price (Coins) | Icon | 3D Preview Model |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Flame Effect Bat** | `bat_flame_effect` | `CricketBat` | Legendary | 2,500 🪙 | 🔥 | Fiery orange neon blade & neon spine |
| **Golden Colour Bat** | `bat_golden` | `CricketBat` | Rare | 300 🪙 | 🏏 | Polished gold mirror blade & gold grips |
| **Flame Effect Ball** | `ball_flame_effect` | `BallSkin` | Legendary | 3,000 🪙 | 🔥 | Flame orange core with orbiting fire ring |
| **Nebula Sphere Ball** | `ball_nebula_sphere`| `BallSkin` | Mythic | 5,500 🪙 | 🌌 | Cosmic violet/indigo core with stardust ring |
| **White Ball** | `ball_white` | `BallSkin` | Rare | 350 🪙 | ⚪ | Pristine white leather with red seam |
| **Golden Sphere Ball** | `ball_golden_sphere`| `BallSkin` | Epic | 1,000 🪙 | 🟡 | Solid polished gold mirror sphere |
| **Gentleman's Bow** | `emote_gentlemans_bow`| `Emote` | Legendary | 2,200 🪙 | 🙇 | 3D avatar dummy in 38° graceful bow |
| **Rookie Star** | `title_rookie_star` | `Title` | Common | 75 🪙 | ⭐ | 3D holographic title crest |
| **Century Master** | `title_century_master`| `Title` | Rare | 600 🪙 | 💯 | 3D holographic title crest |
| **Spin Wizard** | `title_spin_wizard` | `Title` | Epic | 1,400 🪙 | 🧙 | 3D holographic title crest |
| **Hand Cricket Legend** | `title_handcricket_legend`| `Title` | Mythic | 5,000 🪙 | 👑 | 3D holographic gold crown crest |
| **Golden Border** | `border_golden` | `Nameplate` | Rare | 500 🪙 | 🖼️ | 3D golden border plate & gold crown |
| **Fire Border** | `border_fire` | `Nameplate` | Legendary | 2,800 🪙 | 🔥 | 3D blazing crimson frame with flame border |
| **Cyberpunk Border** | `border_cyberpunk` | `Nameplate` | Epic | 1,500 🪙 | 🌐 | 3D cyan/magenta neon cyberpunk frame |
| **Royal Amethyst Border** | `border_royal_amethyst`| `Nameplate`| Mythic | 3,800 🪙 | 💎 | 3D royal purple crystal border & jewel crest |

---

## 4. Old Premium Products Removed From Robux Store

The following standalone Robux items were removed from the player-facing premium cosmetics view (retained for legacy ownership and bundled contents):
* `bat_diamond_elite`, `bat_cosmic_legend`, `ball_neon_prism`, `celeb_confetti_blast`, `plate_vip_crown`, `title_arena_vip`, `theme_cosmic_stadium`

---

## 5. New Premium Robux Shop Products

| Product Name | ItemId | Category | Rarity | Robux Price | Icon | 3D Preview Model | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Thunder Strike** | `effect_thunder_strike` | `Celebration` | Mythic | R$199 | ⚡ | Electric lightning bolt core & sparks | Sentinel (0) |
| **Grand Fireworks Celebration** | `effect_grand_fireworks` | `Celebration` | Legendary | R$149 | 🎆 | Multi-color firework starburst orb | Sentinel (0) |
| **Back Flip** | `emote_back_flip` | `Emote` | Epic | R$99 | 🤸 | 3D avatar dummy in acrobatic tucked flip | Sentinel (0) |
| **Spin Master** | `emote_spin_master` | `Emote` | Legendary | R$149 | 🌀 | 3D avatar dummy spinning ball on fingertip | Sentinel (0) |
| **Speed** *(Cosmetic Only)* | `effect_speed` | `LobbyEffect` | Epic | R$149 | 💨 | Cyan wind streak slipstream aura | Sentinel (0) |
| **Stardust Around the Player** | `effect_stardust` | `LobbyEffect` | Rare | R$99 | ✨ | Swirling golden & purple stardust aura | Sentinel (0) |
| **Blazing Steps** | `effect_blazing_steps` | `LobbyEffect` | Legendary | R$199 | 🔥 | Fiery flame footprints pillar & embers | Sentinel (0) |

*Note: All sentinel ProductIds (`0`) safely display "COMING SOON" in the storefront and prevent invalid purchases until live Creator Dashboard Developer Product IDs are entered.*

---

## 6. Preserved Systems & Bundles

1. **GamePasses (Preserved):**
   * `VIP Arena Pass` (PassId: `3709223169`) — Live and operational.
   * `Coin Booster` (PassId: `0`) — Sentinel / Coming Soon.
   * `XP Booster` (PassId: `0`) — Sentinel / Coming Soon.
2. **Value Bundles (Preserved):**
   * `Champion Grand Bundle` (ProductId: `3709300951`, R$699, R$1,400 Value)
   * `Starter Power Pack` (ProductId: `3709301027`, R$149, R$350 Value)
   * `All-Star FX Bundle` (ProductId: `3709301064`, R$399, R$900 Value)
3. **Featured Bundles Presentation:**
   * Removed separate "Featured Deals" presentation tab from Premium Store. Value Bundles are accessed cleanly under the dedicated **`🎁 Value Bundles`** sub-tab.

---

## 7. Dedicated Value Bundle Detail UI

When a player selects any Value Bundle or clicks **`[INSPECT 📦]`**:
1. A rich modal window opens in the dark-gold arena theme.
2. Header displays the bundle name, icon, savings badge (`✨ R$1,400 Value`), and description.
3. Every single included product is listed with:
   * Item Icon
   * Item Name
   * Category and Rarity tags with rarity stroke
   * Dedicated **`[👁️ PREVIEW]`** button for EACH item.
4. Tapping **`[👁️ PREVIEW]`** loads the bespoke 3D model into the ViewportFrame inspector.
5. Tapping **`[BUY BUNDLE 🛒]`** prompts a purchase confirmation modal with item breakdown before initiating server-authoritative Roblox purchase flow.

---

## 8. Universal 3D Cosmetic Preview Coverage

* **Normal Shop:** Every bat, ball, emote, title, and border has a direct `[👁️]` preview button.
* **Premium Shop:** Every victory celebration, emote, and player effect aura has a direct `[👁️]` preview button.
* **Value Bundles:** Every included cosmetic within a bundle has its own independent `[👁️ PREVIEW]` button.
* **Safety:** Previews are purely client-side ViewportFrame models and never grant ownership or alter saved equipped states.

---

## 9. Final Audit Status

| Category | Status | Notes |
| :--- | :--- | :--- |
| **Normal Shop** | **PASS** | Only exact 15 requested items appear across Bats, Balls, Emotes, Titles, Borders. |
| **Premium Shop** | **PASS** | Only exact 7 requested premium items appear across Effects, Emotes, Player FX. |
| **Normal Shop Effects** | **PASS** | All effects removed from Normal Coin Shop. |
| **GamePasses** | **PASS** | VIP Arena Pass and booster pass slots preserved. |
| **Value Bundles** | **PASS** | All 3 Value Bundles preserved with exact contents and receipt handling. |
| **Featured Bundles** | **PASS** | Redundant featured section removed; Value Bundles housed in dedicated tab. |
| **Bundle Detail UI** | **PASS** | Modal implemented with individual item cards and preview buttons. |
| **Preview System** | **PASS** | 100% preview coverage across all items and bundles with bespoke 3D models. |
| **Inventory Integration** | **PASS** | Real-time sync on purchase, Equip/Unequip functional, legacy items preserved. |
| **Purchase Flow** | **PASS** | Server-authoritative validation, economy coin deduction, idempotent receipts. |
| **Data Persistence** | **PASS** | ProfileManager DataStore saves, rejoining preserves all ownership. |
| **OVERALL** | **READY** | Ready for deployment. |
