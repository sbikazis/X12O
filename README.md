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

## Player progress
- Completed Classic, AI and Arena matches are saved locally on the device.
- The profile shows match totals, X-side wins/losses/draws, win rate, points and recent results.
- The local history keeps the latest 50 completed matches, including versioned move/ability command logs for deterministic replay. It is not synced to a server or other devices.
- Classic, AI and Arena gameplay now pass through one deterministic match reducer that validates turn ownership and command sequence numbers. This is the foundation for a future server-authoritative multiplayer host; online play is not active yet.
- Daily missions grant a one-time 50 XP reward, track consecutive completion streaks and preserve the personal best streak locally.
- Seven-day and 30-day streak milestones unlock profile achievements.

## Technology
Flutter and Dart, Android-first. Custom Material 3 identity with electric cyan, coral and warm-gold accents. Animated Flutter UI and a pure Dart rules engine isolated from presentation. Local persistence uses shared_preferences. Unit tests and GitHub Actions CI build the Android release APK.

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
4. **Social — not active:** private rooms, invitations, matchmaking, server-authoritative matches and ranked seasons.
5. **Release — not active:** Arabic, English and French localization, privacy disclosures, store assets and real-device QA.

Online multiplayer, private rooms, matchmaking and online rankings are not active yet. Daily challenges currently run locally on the device.
