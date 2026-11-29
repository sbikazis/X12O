# X12O

A premium hybrid strategy game built around a 12×12 XO battlefield.

## Classic rules
- X starts; players alternate placing one mark in any empty cell.
- Each distinct contiguous window of three identical marks in a straight line scores one point.
- A run of four contains two overlapping scoring windows; a run of five contains three.
- Horizontal, vertical and both diagonal directions count. Crossing lines score independently.
- Classic matches end when all 144 cells are filled. The higher score wins; equal scores draw.

## Play modes
- **Classic local:** two players share one device.
- **AI Challenge:** offline opponent with Easy, Medium and Hard difficulty choices.
- **Arena local:** tactical two-player mode with energy-powered Eraser, Shield, Block, Swap, Double Move and Scanner abilities. Arena ends when no playable cells remain.
- **Private online rooms:** invite-code Classic matches over WebSockets, with server-validated turns and server-owned scoring. Arena online, public matchmaking and ranked seasons are not active yet.

## Player progress
- Completed Classic, AI and Arena matches are saved locally on the device.
- The profile shows match totals, X-side wins/losses/draws, win rate, points and recent results.
- The local history keeps the latest 50 completed matches, including versioned move/ability command logs for deterministic replay. It is not synced to a server or other devices.
- Classic, AI and Arena local gameplay pass through one deterministic match reducer that validates turn ownership and command sequence numbers. Private online Classic matches use a Cloudflare Durable Object per room; the server validates each move and persists the authoritative board.
- Daily missions grant a one-time 50 XP reward, track consecutive completion streaks and preserve the personal best streak locally.
- Seven-day and 30-day streak milestones unlock profile achievements.

## Technology
Flutter and Dart, Android-first. Custom Material 3 identity with electric cyan, coral and warm-gold accents. Animated Flutter UI and a pure Dart rules engine isolated from presentation. Local persistence uses shared_preferences. Private online rooms use a Cloudflare Worker, SQLite-backed Durable Objects and WebSockets. Flutter and Worker checks run in GitHub Actions.

## Run locally
Install Flutter and Android SDK, then run:
    flutter create --platforms=android --project-name=x12o .
    flutter pub get
    flutter analyze
    flutter test
    flutter run

## Roadmap
1. **Foundation — implemented:** Classic, Arena and offline AI, scoring engine, rules, local profile and CI.
2. **Game feel — in progress:** scoring feedback, haptics and tactical feedback are implemented; sound controls, onboarding and accessibility polish remain.
3. **Retention — in progress:** daily missions, XP, achievements and persistent streaks are implemented; match analysis and Arena balance simulations remain.
4. **Social — in progress:** private invite-code Classic rooms and server-authoritative moves are implemented; Arena rooms, public matchmaking, player accounts and ranked seasons remain.
5. **Release — not active:** Arabic, English and French localization, privacy disclosures, store assets and real-device QA.

Online multiplayer, private rooms, matchmaking and online rankings are not active yet. Daily challenges currently run locally on the device.

## Languages

The app includes English, Arabic, French, Japanese, Spanish, and Portuguese UI translations. Arabic uses right-to-left layout through Flutter's localization delegates. Players can switch languages from the globe menu on the home screen; the selection is saved on the device.
