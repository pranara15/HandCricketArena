# Hand Cricket Arena — Phase 3: Complete Ball-by-Ball Gameplay

> **Lead Architect Brief**: This is the complete Hand Cricket ball-by-ball gameplay implementation, building on the Phase 2B infrastructure. Phase 3 adds the full match lifecycle: cinematic intro, coin toss, innings, number selection, simultaneous reveal, scoring, wickets, innings break, winner detection, and the results screen — all server-authoritative.

---

## Project Directory → Roblox Studio Mapping

```
HandCricketArena/
│
├── ReplicatedStorage/                  → ReplicatedStorage in Studio
│   └── Shared/
│       ├── Config/GameConfig.lua             (CRICKET, MATCH_AUDIO, ANIMATION_IDS, MATCH_CAMERAS, COMMENTARY added)
│       ├── Constants/Enums.lua               (MatchPhase, TossCall, BattingRole, CrowdReaction, SpecialMoment + 8 RemoteEvents + 10 Signals added)
│       ├── Types/Types.lua                   (ModuleScript - unchanged)
│       ├── Signals/SignalBus.lua             (ModuleScript - unchanged)
│       └── Utilities/                        (TweenUtil, MathUtil, SoundUtil, TableUtil - unchanged)
│
├── ServerScriptService/                → ServerScriptService in Studio
│   ├── Services/
│   │   ├── RemoteService.server.lua          (8 new Phase 3 RemoteEvents registered)
│   │   ├── MatchmakingService.server.lua     (unchanged)
│   │   ├── ServerRegistry.server.lua         (unchanged)
│   │   ├── PrivateServerManager.server.lua   (unchanged)
│   │   └── TeleportManager.server.lua        (unchanged)
│   ├── Managers/
│   │   ├── MatchManager.server.lua           (initializeMatch() now delegates to CricketGameplayService)
│   │   ├── CricketGameplayService.server.lua [NEW Phase 3] — full gameplay engine
│   │   ├── AnimationStateManager.server.lua  [NEW Phase 3] — animation broadcast
│   │   ├── PlayerStateManager.server.lua     (unchanged)
│   │   ├── QueueManager.server.lua           (unchanged)
│   │   ├── PartyManager.server.lua           (unchanged)
│   │   ├── SpectatorManager.server.lua       (unchanged)
│   │   └── LiveMatchFeedManager.server.lua   (unchanged - called by CricketGameplayService)
│   └── Systems/
│       └── InteractionSystem.server.lua      (unchanged)
│
└── StarterPlayer/                      → StarterPlayer in Studio
    └── StarterPlayerScripts/
        ├── Controllers/
        │   ├── LobbyController.client.lua    (LocalScript — ENTRY POINT; add MatchController.init() call)
        │   ├── MatchController.client.lua    [NEW Phase 3] — client match orchestrator
        │   ├── MatchCameraController.client.lua [NEW Phase 3] — cinematic match cameras
        │   ├── CameraController.client.lua   (unchanged)
        │   ├── InputController.client.lua    (unchanged)
        │   └── InteractionController.client.lua (unchanged)
        ├── UI/
        │   ├── MatchHUDController.client.lua [NEW Phase 3] — full broadcast HUD
        │   ├── HUDController.client.lua      (unchanged)
        │   ├── LobbyGUI.client.lua           (unchanged)
        │   ├── QueueUIController.client.lua  (unchanged)
        │   ├── LoadingScreenController.client.lua (unchanged)
        │   ├── LiveFeedController.client.lua (unchanged)
        │   └── PartyUIController.client.lua  (unchanged)
        └── Systems/
            ├── NetworkManager.client.lua     (8 new Phase 3 remote bridges added)
            ├── SoundSystem.client.lua        [NEW Phase 3] — match audio framework
            ├── CrowdSystem.client.lua        [NEW Phase 3] — crowd reactions + particles
            ├── CommentarySystem.client.lua   [NEW Phase 3] — animated commentary ticker
            ├── AnimationController.client.lua [NEW Phase 3] — character animation playback
            ├── AmbientSystem.client.lua      (unchanged)
            └── ParticleSystem.client.lua     (unchanged)
```

---

## Architectural Overview — Phase 3 Data Flow

```
MatchManager.initializeMatch(matchRecord)
    │
    └─► CricketGameplayService.startMatch(matchRecord)        [Server]
            │
            ├─► fires MatchIntroStart RemoteEvent ─────────────────────────►│
            │                                                               │
            ├─► fires TossResult RemoteEvent ──────────────────────────────►│
            │                                                               │
            ├─► receives TossRequest / TossChoiceRequest ◄──────────────── │
            │       └─ conductToss() → assignRoles()                        │
            │                                                               │
            ├─► startBall() loop:                                           │
            │       ├─ fires CountdownTick (every second)─────────────────►│
            │       ├─ receives NumberSubmit from BOTH players ◄──────────  │
            │       └─ resolveBall():                                        │
            │           ├─ fires BallResult ──────────────────────────────►│
            │           ├─ fires MatchStateSync ────────────────────────── ►│
            │           └─ AnimationStateManager.broadcast()               │
            │               └─ fires PlayerAnimUpdate ───────────────────► │
            │                                                               │
            ├─► startInningsBreak():                                        │
            │       └─ fires InningsBreak ───────────────────────────────► │
            │                                                               │
            └─► finishMatch():                                              │
                    └─ fires MatchResult ─────────────────────────────────► │
                         └─ MatchManager.endMatch() (Play Again / Lobby)
                                                                            │
                                                                 NetworkManager (Client)
                                                                 bridges all remotes to SignalBus
                                                                            │
                                                                 MatchController (Client)
                                                                 ┌──────────┼──────────┐
                                                                 ▼          ▼          ▼
                                                            MatchHUD    MatchCamera  CrowdSystem
                                                           Controller   Controller
                                                                 │
                                                        CommentarySystem  SoundSystem  AnimController
```

---

## Explanation of Every New Module

### Server

#### `CricketGameplayService.server.lua` [NEW]
The entire server-side cricket engine. Implements:
- **Intro phase**: fires `MatchIntroStart` with player data, waits `INTRO_DURATION` seconds
- **Toss phase**: random coin flip, validates caller, broadcasts `TossResult`
- **Role assignment**: toss winner fires `TossChoiceRequest`, assigns Batter/Bowler
- **Ball loop**: per-ball 10-second server timer, collects both `NumberSubmit` events
- **Ball resolution**: matching numbers = OUT; different numbers = runs = batter's number
- **Innings break**: records first innings score, swaps roles, resets counters, fires `InningsBreak`
- **Win conditions**: chase complete, all overs done, lower score defense
- **Disconnect handling**: opponent disconnect → remaining player wins
- **Milestone detection**: 25/50/75/100 run celebrations embedded in `BallResult` payload
- **Live feed**: updates `LiveMatchFeedManager` after every ball (stadium LED boards)
- **Match end**: calls `MatchManager.endMatch()` to trigger Play Again / Return flow

#### `AnimationStateManager.server.lua` [NEW]
Lightweight animation intent broadcaster with per-type cooldown to prevent spam. Exposes `broadcast(targets, targetPlayer, animType, force?)` called by CricketGameplayService.

### Client Controllers

#### `MatchController.client.lua` [NEW]
Central client orchestrator. Initialises all sub-systems, wires all 7 SignalBus gameplay events, coordinates the full match UI lifecycle in response to server events. Handles toss relay, number submission, innings transitions, and cleanup.

#### `MatchCameraController.client.lua` [NEW]
Six camera modes: Intro (wide VS angle), Toss (overhead close-up), Batting (behind-batter with per-ball jitter), Wicket (tight push + camera shake), InningsBreak (aerial), Victory (orbiting RunService loop). All transitions use TweenService with Cubic easing.

### Client UI

#### `MatchHUDController.client.lua` [NEW]
Full broadcast-quality HUD built via code (no pre-placed Studio GUIs). Contains:
- **Player Intro Screen**: animated VS screen with two player cards (navy/crimson), level, rank, win count placeholders
- **Toss Screen**: spinning coin animation (RunService-driven X-scale oscillation), Heads/Tails buttons for P1
- **Toss Choice Screen**: Bat First / Bowl First buttons for toss winner
- **Scoreboard Bar**: persistent top-bar with batter name/score, overs, CRR, target/required, bowler name
- **Ball Dot Tracker**: 6 dots per over with color coding (grey→green for runs, gold for six, red for wicket)
- **Number Selection Panel**: 6 large animated buttons (hover scale, click confirm, gold highlight on selection)
- **Timer Ring**: countdown label + UIStroke color urgency indicator
- **Commentary Ticker**: bottom bar with CommentarySystem label
- **Innings Break Overlay**: score recap + target
- **Result Screen**: full stats table (7 rows), winner heading, Play Again / Lobby buttons (delayed appearance)

### Client Systems

#### `SoundSystem.client.lua` [NEW]
Creates all Sound instances from `GameConfig.MATCH_AUDIO` once at init. Exposes `play()`, `startLoop()`, `stopLoop()`, `stopAll()`. Uses `TweenUtil.fadeInSound/fadeOutSound` for smooth transitions.

#### `CrowdSystem.client.lua` [NEW]
World-space `ParticleEmitter` bursts from a high anchor Part, combined with SoundSystem calls. Six reaction types with distinct visual signatures. Confetti uses staggered colored burst waves. Fireworks uses 6 sequential explosions.

#### `CommentarySystem.client.lua` [NEW]
Typewriter animation (28 chars/second) writing into the HUD's commentary TextLabel. Picks lines from `GameConfig.COMMENTARY` pools by type. Cancels in-progress typewriting cleanly when a new line arrives.

#### `AnimationController.client.lua` [NEW]
Client-side animation driver. Loads `Animation` objects from `GameConfig.ANIMATION_IDS` on demand, caches them, plays them on the target character's `Animator`. Stances loop; action animations play once. Gracefully no-ops when ID is 0 (placeholder state). Handles cross-fade with `track:Stop(0.15)`.

---

## New RemoteEvents (Phase 3)

| Event Name | Direction | Purpose |
|---|---|---|
| `TossRequest` | Client→Server | P1 calls Heads or Tails |
| `TossChoiceRequest` | Client→Server | Toss winner picks Bat or Bowl |
| `NumberSubmit` | Client→Server | Player submits number 1-6 each ball |
| `MatchIntroStart` | Server→Client | Triggers VS intro screen |
| `TossResult` | Server→Client | Coin outcome + who won |
| `MatchStateSync` | Server→Client | Full authoritative state |
| `BallResult` | Server→Client | Per-ball resolution payload |
| `CountdownTick` | Server→Client | Per-second ball countdown |
| `InningsBreak` | Server→Client | Innings break screen trigger |
| `MatchResult` | Server→Client | Final result + stats payload |
| `PlayerAnimUpdate` | Server→Client | Animation instruction |

---

## Studio Setup — Final Steps

### 1. Wire MatchController into LobbyController

In `LobbyController.client.lua`, add before the `init()` call chain:
```lua
local MatchController = require(script.Parent:WaitForChild("MatchController"))
MatchController.init()
```

### 2. Animation IDs (Optional)
Replace zeros in `GameConfig.ANIMATION_IDS` with real Roblox animation asset IDs to activate character animations. The game is fully functional with placeholders — characters just use default Roblox idle.

### 3. Sound IDs (Optional)
Update `GameConfig.MATCH_AUDIO` IDs with preferred sounds. Current IDs use publicly available Roblox audio that may vary by region.

### 4. Studio Test
- Run 2-player local test (Start > 2 Players)
- Both players are auto-paired by the existing `QueueManager` + `MatchmakingService`
- `MatchManager.startSimulatedMatch()` is called by `TeleportManager` in Studio mode
- Full match flow runs in same server instance

---

## Phase 3 Completion Checklist

- [x] `Enums.lua` extended: MatchPhase, TossCall, BattingRole, CrowdReaction, SpecialMoment + remotes + signals
- [x] `GameConfig.lua` extended: CRICKET, MATCH_AUDIO, ANIMATION_IDS, MATCH_CAMERAS, COMMENTARY
- [x] `RemoteService.server.lua`: 11 new Phase 3 RemoteEvents registered
- [x] `CricketGameplayService.server.lua` created (full gameplay engine)
- [x] `AnimationStateManager.server.lua` created
- [x] `MatchManager.server.lua` hook wired to CricketGameplayService
- [x] `NetworkManager.client.lua` extended: 8 new gameplay remote bridges
- [x] `MatchCameraController.client.lua` created (6 camera modes + shake + orbit)
- [x] `SoundSystem.client.lua` created (15 match sounds)
- [x] `CrowdSystem.client.lua` created (6 reaction types + particles + fireworks)
- [x] `CommentarySystem.client.lua` created (typewriter + 8 commentary pools)
- [x] `AnimationController.client.lua` created (Animator + cross-fade)
- [x] `MatchHUDController.client.lua` created (8 screens/panels, full broadcast UI)
- [x] `MatchController.client.lua` created (central client orchestrator)

---

## What Was NOT Implemented (By Design)

- ❌ Tournaments
- ❌ Battle Pass
- ❌ Monetization
- ❌ Progression systems / seasons
- ❌ DataStore persistence (placeholder profiles used — Phase 4)
