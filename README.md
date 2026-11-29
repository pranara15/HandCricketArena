# 🏏 HandCricketArena

> The classic South Asian playground game — now in your browser!

**HandCricketArena** is a fast-paced, turn-based digital adaptation of the beloved hand cricket game played by millions of kids across South Asia. Pick a number, face off against an AI or a friend, and chase the highest score before you get out!

---

## 🎮 What is Hand Cricket?

Hand cricket (also known as *finger cricket*) is a simple yet thrilling game where:

- **Batting**: The batter chooses a number (1–6) each turn.
- **Bowling**: The bowler simultaneously picks a number (1–6).
- **Scoring**: If the numbers **differ**, the batter scores the chosen number.
- **Out**: If both players pick the **same number**, the batter is out!

The player with the highest score after both innings wins. Simple rules, endless fun.

---

## ✨ Features

- 🤖 **AI Opponent** — Play solo against a smart AI with adaptive difficulty (Easy / Medium / Hard)
- 👥 **2-Player Mode** — Pass-and-play locally with a friend
- 🏟️ **Multiple Game Modes**
  - Classic (1 inning each)
  - T20 (20-over limit)
  - Test Match (unlimited overs, highest score after 2 innings wins)
- 📊 **Live Scoreboard** — Ball-by-ball commentary and live score tracking
- 🏆 **Leaderboard** — Track your personal bests and compete globally
- 🎨 **Stadium Themes** — Choose from iconic cricket venues as your backdrop
- 🔊 **Sound Effects** — Crowd cheers, wicket sounds, and commentary

---

## 🚀 Getting Started

### Prerequisites

- [Node.js](https://nodejs.org/) v18+
- npm or pnpm

### Installation

```bash
# Clone the repository
git clone https://github.com/yourusername/handcricketarena.git
cd handcricketarena

# Install dependencies
npm install

# Start the development server
npm run dev
```

Then open [http://localhost:3000](http://localhost:3000) in your browser.

### Build for Production

```bash
npm run build
npm start
```

---

## 🕹️ How to Play

1. **Choose a mode** — Solo vs AI or 2-Player
2. **Toss** — A coin flip decides who bats first
3. **Batting turn** — Click or press a number key (1–6) to score runs
4. **Bowling turn** — Pick a number to try to get the batter out
5. **Innings switch** — After getting out, the roles reverse
6. **Win** — The player who scores more runs wins the match!

### Controls

| Action | Keyboard | UI |
|--------|----------|----|
| Pick 1 | `1` | Button |
| Pick 2 | `2` | Button |
| Pick 3 | `3` | Button |
| Pick 4 | `4` | Button |
| Pick 5 | `5` | Button |
| Pick 6 | `6` | Button |
| Restart | `R` | Restart button |

---

## 🛠️ Tech Stack

| Layer | Technology |
|-------|------------|
| Frontend | React + TypeScript |
| Styling | Tailwind CSS |
| Animation | Framer Motion |
| State | Zustand |
| Backend | Node.js + Express |
| Database | PostgreSQL (leaderboards) |
| Deployment | Vercel / Railway |

---

## 📁 Project Structure

```
handcricketarena/
├── src/
│   ├── components/        # UI components (Scoreboard, PlayerCard, etc.)
│   ├── pages/             # App pages (Home, Game, Leaderboard)
│   ├── game/              # Core game logic
│   │   ├── engine.ts      # Match engine & rules
│   │   ├── ai.ts          # AI opponent logic
│   │   └── scoring.ts     # Run & wicket calculations
│   ├── store/             # Zustand state management
│   └── assets/            # Sounds, images, themes
├── server/
│   ├── routes/            # API routes
│   └── db/                # Database models & migrations
├── public/
├── tests/
├── package.json
└── README.md
```

---

## 🤖 AI Difficulty Levels

| Level | Strategy |
|-------|----------|
| **Easy** | Picks randomly (1–6) |
| **Medium** | Avoids repeating last 2 picks; mild pattern mixing |
| **Hard** | Tracks your frequency history and predicts your next pick |

---

## 🗺️ Roadmap

- [ ] Online multiplayer (WebSockets)
- [ ] Tournament bracket mode
- [ ] Mobile app (React Native)
- [ ] Custom avatar & jersey builder
- [ ] Daily challenge mode
- [ ] Replay & share innings highlights

---

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Commit your changes: `git commit -m 'Add amazing feature'`
4. Push to the branch: `git push origin feature/amazing-feature`
5. Open a Pull Request

Please read [CONTRIBUTING.md](CONTRIBUTING.md) for coding standards and contribution guidelines.

---

## 📄 License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgements

- Inspired by the hand cricket games played in every school corridor and rooftop across South Asia 🇮🇳 🇵🇰 🇱🇰 🇧🇩
- Cricket scoring logic reference: [ESPN Cricinfo](https://www.espncricinfo.com)
- Sound effects: [Freesound.org](https://freesound.org)

---

<p align="center">
  Made with ❤️ and nostalgia · <strong>HandCricketArena</strong>
</p>
