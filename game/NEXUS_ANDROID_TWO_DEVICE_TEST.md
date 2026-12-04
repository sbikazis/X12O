# NEXUS Android Two-Device Online Release Gate

Status: **automated server/client coverage is being strengthened; physical-device execution remains an explicit release gate**.

## Candidate build

- Branch: `main`
- Candidate commit and APK are intentionally not pinned until the latest Flutter CI run passes analysis, all tests and Android Release build.
- Latest candidate runs: [Flutter Actions](https://github.com/sbikazis/X12O/actions) · [Worker Actions](https://github.com/sbikazis/X12O/actions)

After CI is green, download the `x12o-release-apk` artifact from that exact Flutter run and install the same APK on both Android devices. Do not mix builds or use an older artifact.

## Important environment note

The current production build defaults to `https://x12o-match.pubget.workers.dev`. Unless a separately configured test endpoint is supplied in a future build, these tests create real test player profiles, rooms, match records, and replay data in the connected service. Use disposable QA names (for example, `QA-ANDROID-A` and `QA-ANDROID-B`), not personal profile names. Do not use ranked/public matchmaking for this gate.

## Test setup

1. Use two Android phones on stable internet. Keep both devices charged and set automatic date/time.
2. Install the same candidate APK on both phones and launch X12O.
3. Complete onboarding with unique QA names. Allow the app to finish creating each online profile.
4. On both phones, open **Match → Online Rival → X12O — The Nexus → NEXUS Online**.
5. Select two distinct forces on each device and choose **Endless Convergence** for the disconnect-grace test.

## Required checks

| ID | Action | Pass condition |
|---|---|---|
| AND-01 | Device A creates a private room; Device B joins using its 8-character code | Both enter the same match with opposite seats, correct names/forces, and the same match ID |
| AND-02 | A performs a legal deploy; B performs a legal action on B's turn | Both devices show identical authoritative state, revision, active seat, and clock after each action |
| AND-03 | Send a stale action by reconnecting an older client session if reproducible | Server rejects it; client resynchronizes to the current revision without duplicating a move |
| AND-04 | Put B in background for 10 seconds, then foreground it | Match resumes with the latest board, clock, and turn; no duplicate action appears |
| AND-05 | Disable B's network for less than 45 seconds, then restore it | A sees B go OFFLINE then return ONLINE; B resumes the same match and authoritative snapshot |
| AND-06 | In an Endless Convergence room, make B the active seat, disable B's network and keep it offline beyond 45 seconds | Server ends with `disconnect_forfeit`; A sees the result and B's replay is saved |
| AND-07 | Open the saved NEXUS replay from a participating profile | Replay contains ordered start/actions/disconnect/reconnect/forfeit/final events as applicable; event count and final result agree |
| AND-08 | Create a Standard Nexus room and wait through the first 3-minute round | Both devices show the same round scorecard, enter the 30-second break, then show round 2 with the alternating starter |
| AND-09 | During an active turn, do not act for 25 seconds | Server applies one automatic WAIT; both devices show the same revision and the action timer resets; repeated violations follow the documented forfeit policy |

The online match UI now shows the rival as **OFFLINE** when the Worker broadcasts a disconnect, and clears that state on the reconnect broadcast. Confirm both transitions on Device A during AND-05.

## Evidence to record

For each check, record pass/fail, Android model + OS version, app commit above, approximate local time, and a screenshot of the relevant match/result screen. For AND-05 and AND-06, record the disconnect/reconnect/forfeit messages on Device A. Redact room codes and player tokens before sharing logs.

## Release-gate rule

The automated Worker Durable Object test already exercises the full 45-second expiry and replay persistence, and Flutter CI verifies analysis, tests, and release APK compilation. **Do not mark Online Release closed until AND-01 through AND-07 pass on two real Android devices.** Any failure must be fixed and re-run on a new candidate build.