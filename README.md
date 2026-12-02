# X12O — THE NEXUS

**Every connection changes the universe.**

X12O is transitioning from its original 12×12 XO/Classic and Arena game into **THE NEXUS**, a two-player cosmic hex strategy game. The NEXUS design source of truth is [the Game Design Document](game/X12O_THE_NEXUS_GDD.md). The current implementation status and remaining work are tracked in the [NEXUS implementation audit](game/NEXUS_IMPLEMENTATION_AUDIT.md).

## THE NEXUS — current implementation

- Radius-3 hex battlefield with 37 legal cells, seven Relays and two immutable Anchors.
- Connected-node network gameplay, Action Points, Energy, deployment, movement, strikes, shields and fortification.
- Six cosmic force abilities: VOID, TIDE, NOVA, LIFE, CHAOS and CHRONOS.
- TRIAD, BRIDGE and CROWN formations; Relay control, dominance, core-collapse and surrender adjudication.
- QUICK RIFT, STANDARD NEXUS, CHAMPION'S RIFT and ENDLESS CONVERGENCE match formats with clocks and judge scorecards.
- Local/AI NEXUS match flow, force selection and an interactive rules tutorial.
- Private NEXUS rooms and public casual matchmaking using a separate versioned Cloudflare Worker/Durable Object protocol, server-owned rules and clocks, WebSocket updates, reconnect grace, and persistent match history with authenticated event-based hex-board replay.

**Important limitations:** NEXUS online currently supports private invite-code rooms, not public NEXUS matchmaking. The local NEXUS AI offers four selectable levels (INITIATE, STRATEGIST, COMMANDER and NEXUS) and five selectable evaluation personas (BALANCED, CONQUEROR, WARDEN, DISRUPTOR and ARCHITECT). Higher levels use bounded opponent-response search. Persona-specific evaluation is covered by tests, and a deterministic 450-match sweep covers every two-force pairing, both starting positions and 32 decisions per match. The sweep uses the official 100-point judge scorecard and tactical-impact weights, sampling one simulation time unit per accepted decision. It is a turn-step proxy, not proof of competitive balance or a substitute for real-clock tournament simulations. Email/Google authentication, full guest linking, NEXUS seasons/ranked queue, full NEXUS localization and balance simulation remain unfinished. Replay is currently available for completed online matches; a real completed-match playback still needs the two-device validation gate. Two-device live validation is still a release gate.

## Legacy compatibility

The original Classic/Arena engines, screens, data and backend routes remain in the repository during the transition. They are retained for compatibility and must not be mistaken for the intended final NEXUS product experience.

## Technology

- Flutter/Dart Android application.
- Pure Dart NEXUS rules engine and a corresponding server-side JavaScript rules implementation.
- Cloudflare Worker, D1 and Durable Objects for authoritative online play and player data.
- GitHub Actions for Flutter analysis, tests, Android release APK build, and Worker checks.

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

Do not describe NEXUS online as release-ready until two independent player accounts/devices have completed a full match including reconnect, clock expiry and round transition. Do not enable ranked release until rules parity, replay, security, balance simulation and Android QA gates pass.

## Languages declared

English, Arabic, French, Japanese, Spanish and Portuguese are declared in the app. Declaration does not mean every NEXUS screen is fully translated; see the implementation audit for the localization gap.
