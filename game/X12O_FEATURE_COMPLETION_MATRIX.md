# X12O — THE NEXUS Feature Completion Matrix

**Date:** 2026-12-11  
**Source:** [Master Specification](X12O_MASTER_SPECIFICATION.md) · [GDD](X12O_THE_NEXUS_GDD.md) · [Implementation Audit](NEXUS_IMPLEMENTATION_AUDIT.md)

This is an execution tracker, not a claim that every item is finished. Status is evidence-based and should be updated only after source inspection and relevant tests. Concrete implementation and test paths are mapped in [Source-to-Spec Traceability](X12O_SOURCE_TRACEABILITY.md). Screen-by-screen control acceptance is tracked in [UI Interaction Acceptance](X12O_UI_INTERACTION_ACCEPTANCE.md).

## Status definitions
- **Implemented core:** meaningful implementation exists; edge cases or runtime acceptance may remain.
- **Partial:** some components exist, but the user-facing system is incomplete.
- **Not implemented:** no NEXUS-complete implementation has been verified.
- **Blocked by gate:** implementation exists, but a required test or real-device/release gate has not passed.

## Work queue

| Priority | Domain | Status | Work required | Verification / exit condition |
|---|---|---|---|---|
| P0 | Documentation/source parity | In progress | Map every GDD/master requirement to source paths, tests and audit evidence; resolve contradictions | Every requirement has owner paths, tests and truthful status |
| P0 | AI benchmark integrity | Measured imbalance; tuning and validation open | 4,500-match / 32-decision rerun completed. Investigate 55.6% first-seat wins, CONQUEROR 82.7% wins, DISRUPTOR 39.3%; tune narrowly and repeat identical configuration | Before/after report; seat-balanced methodology; deterministic tests; no real-time balance claim from turn-step proxy |
| P0 | Dart/Worker rules parity | Implemented core | Add generated edge cases and full replay equivalence | Shared vectors pass both runtimes |
| P0 | Online physical QA | Blocked by gate; automated two-seat smoke expanded | Worker Durable Object CI exercises two authenticated WebSocket seats, authoritative action/ability synchronization, stale revision recovery, rival disconnect/reconnect presence, full 45-second active-seat forfeit and replay persistence. Flutter now renders rival OFFLINE/online presence. | AND-01 through AND-09 completed on two physical Android devices using the same green candidate APK |
| P1 | NEXUS-first navigation and visible controls | Partial; expanded widget acceptance suite; Flutter CI green on `b9f4213` | Widget journeys now cover Home secondary destinations, all four Classic/Dominion/NEXUS/online setup branches, seven-step tutorial forward/back/complete, local two-player force selection, NEXUS match WAIT/END TURN/restart/guide/surrender-cancel, Trials hint, online lobby validation and accessibility switches/reset. Profile edit/save, profile edit-route, and Friends search/refresh smoke tests are now included; still add friend request/accept/challenge/remove outcomes, live online-match/reconnect/results and legacy Arena/Classic action coverage; deterministic Replay widget controls now pass | Green widget tests plus explicit screen/control inventory; remote actions require mocked contract tests and two-device validation |
| P1 | Audio, haptics, motion | Partial | Reduced-motion preference now persists and applies globally; audio/haptics still need real controls and action feedback | Settings tests + Android device QA |
| P1 | Accessibility | Partial; controls expanded, CI pending | Text scaling, reduced motion, high-contrast mode, sound and haptic preferences persist; 48px IconButton targets and padded Material controls; board exposes 37 labelled coordinate actions; finish full TalkBack journey/announcements, audit custom 48×48 hit areas and measure palette contrast on all states | Accessibility widget tests + TalkBack/compact-device audit |
| P1 | Localization | Partial | Complete all six locales, missing-key CI, Arabic RTL and layout QA | No missing keys; visual QA per locale |
| P1 | Guest/account lifecycle | Partial | Guest recovery/linking; email verification/reset; Google sign-in; session revocation; deletion/export | Identity integration and progress-preservation tests |
| P1 | Profile | Partial | Cloud sync, complete stats, privacy and preferences | Cross-device profile consistency |
| P1 | Social | Partial | NEXUS friend invites, block/report, presence/privacy and abuse handling | Authorization, delivery and abuse tests |
| P2 | Ranked | Not release-ready | Rating updates, anti-smurf, AFK/disconnect, eligibility and fair pairing | Abuse/security/balance gates accepted |
| P2 | Seasons and rewards | Not implemented for NEXUS | Seasonal schedule, reward ledger, archive, cosmetic inventory | Idempotent server-side reward tests; cosmetics confer no advantage |
| P2 | Daily Anomaly | Partial / legacy | Shared deterministic daily NEXUS puzzle, retries and records | Cross-user deterministic puzzle tests |
| P2 | Replay analysis | Core playback controls tested; real-match validation pending | Deterministic widget coverage now verifies timeline seeking, previous/next, autoplay completion, and retry after load failure (Flutter CI `48814020696`) | Validate a completed match captured from two physical devices and confirm exact authoritative state |
| P2 | Release operations | Blocked by physical QA / security review | Flutter CI `48814020696` passed analyze, full tests, Android Release build and uploaded `x12o-release-apk`; no physical-device acceptance claimed | Two-device online protocol AND-01–AND-09, Android runtime smoke, security/privacy review, production config and signed release checklist |
 
## Evidence rules
1. A green unit test does not prove a full feature.
2. A CI APK build does not prove Android runtime behavior.
3. A local Durable Object smoke does not prove real mobile network behavior.
4. A declared locale does not prove complete translation.
5. A selectable menu item does not prove the underlying feature is complete.
6. A benchmark proxy does not prove real-time ranked balance.
7. Every status change must cite a commit, test, CI run or device protocol result.

## Immediate execution order
1. Complete the two-device private-room, synchronization, reconnect, clock/round and replay acceptance using the green candidate APK.
2. Close the highest-impact visible-control gaps in NEXUS Online, Profile/Friends and result/replay journeys with deterministic contract tests.
3. Finish the minimum release-critical localization, accessibility and Android runtime checks.
4. Keep the 4,500-match simulation as a passing regression gate; do not infer real-time balance approval from the turn-step proxy.
5. Defer Ranked, seasons, cosmetics and other nonessential progression until the core release gates pass.
