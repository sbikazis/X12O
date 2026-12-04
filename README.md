# X12O — THE NEXUS

**Every connection changes the universe.**

X12O is transitioning from its original 12×12 XO/Classic and Arena game into **THE NEXUS**, a two-player cosmic hex strategy game. The consolidated product scope and acceptance contract is [the X12O Master Specification](game/X12O_MASTER_SPECIFICATION.md). Exact game rules are defined in the [Game Design Document](game/X12O_THE_NEXUS_GDD.md), the evidence-based [Feature Completion Matrix](game/X12O_FEATURE_COMPLETION_MATRIX.md), the [Source-to-Spec Traceability](game/X12O_SOURCE_TRACEABILITY.md), and the [NEXUS implementation audit](game/NEXUS_IMPLEMENTATION_AUDIT.md), and the [UI interaction acceptance matrix](game/X12O_UI_INTERACTION_ACCEPTANCE.md).

## THE NEXUS — current implementation

- Radius-3 hex battlefield with 37 legal cells, seven Relays and two immutable Anchors.
- Connected-node network gameplay, Action Points, Energy, deployment, movement, strikes, shields and fortification.
- Six cosmic force abilities: VOID, TIDE, NOVA, LIFE, CHAOS and CHRONOS.
- TRIAD, BRIDGE and CROWN formations; Relay control, dominance, core-collapse and surrender adjudication.
- QUICK RIFT, STANDARD NEXUS, CHAMPION'S RIFT and ENDLESS CONVERGENCE formats with server-owned clocks and judge scorecards.
- Local/AI NEXUS match flow, four selectable AI difficulty levels, five evaluation personas and an interactive rules tutorial.
- Private NEXUS invite-code rooms and public casual matchmaking, using a separate versioned Cloudflare Worker/Durable Object protocol. The server owns rules, clocks, validation and results.
- Persistent completed-match event history and participant-authorized replay with step, scrub, autoplay and event timeline.

## Important limitations and release gates

- Public NEXUS matchmaking is **casual only**. Ranked ratings, seasons, anti-smurf controls, abuse/AFK policy and competitive rewards are unfinished.
- The deterministic 450-match AI sweep covers all two-force pairings, both starting positions and 32 decisions per match. It uses the official 100-point judge scorecard and tactical-impact weights, sampling one simulation time unit per accepted decision. This is a turn-step proxy, not a real-clock tournament simulation and not proof of competitive balance.
- Email/Google authentication and complete guest-to-account linking are unfinished; current NEXUS online authentication uses the existing player-token identity.
- Localization is incomplete across the full NEXUS experience. Six locales are declared, but that does not mean every screen has translated copy or has passed RTL/accessibility QA.
- Replay is available for completed online matches created after event persistence was deployed. Production health and replay authorization have been checked, but a real completed-match playback still needs two-device validation.
- Live validation with two independent accounts/devices—including a complete match, reconnect, clock expiry and round transition—remains a release gate.

## Legacy compatibility

The original Classic/Arena engines, screens, data and backend routes remain in the repository during the transition. They are retained for compatibility and must not be mistaken for the intended final NEXUS product experience.

## Technology

- Flutter/Dart Android application.
- Pure Dart NEXUS rules engine and corresponding server-side JavaScript rules implementation.
- Cloudflare Worker, D1 and Durable Objects for authoritative online play and player data.
- GitHub Actions for Flutter analysis, tests, Android release APK build and Worker checks.

## Quality gates

Run locally:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Worker checks:

```bash
cd worker
npm test
```

Do not describe NEXUS Online as release-ready until two independent player accounts/devices have completed a full match including reconnect, clock expiry and round transition. Do not enable ranked release until rules parity, replay, security, format-aware balance simulation and Android QA gates pass.
