# NEXUS Android Two-Device Online Release Gate

Status: **prepared; physical-device execution still required**.

## Candidate build

- Branch: `main`
- Commit: `fe6cd0c7cc6ecbacee148779c1ada36e910b0812`
- CI: [Flutter CI run 46976995810](https://github.com/sbikazis/X12O/actions/runs/46976995810)
- Artifact: `x12o-release-apk` (release APK, 28,595,102 bytes; retained until 2026-12-16)
- Worker integration evidence: [Worker CI run 46976184144](https://github.com/sbikazis/X12O/actions/runs/46976184144)

Download the APK from the Flutter CI run's **Artifacts** section. Install this exact APK on both Android devices; do not mix builds.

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
| AND-01 | Device A creates a private room; Device B joins using its 8-character code | Both enter the same match; seats are A and B |
| AND-02 | A performs one legal action | Both devices receive the same authoritative board, active seat, and revision |
| AND-03 | B performs one legal action | A receives the same new state; no duplicate or stale action is applied |
| AND-04 | Put B in background for 10 seconds, then foreground it | Match remains usable; state is current and no duplicate move appears |
| AND-05 | Disable B's network for less than 45 seconds, then restore it | A sees B disconnect and reconnect; B resumes the same match and latest server state |
| AND-06 | Make B the active seat, then disable B's network and keep it offline beyond the 45-second grace | Server ends the match with `disconnect_forfeit`; A is the winner |
| AND-07 | Open the saved NEXUS replay from the participating profile | Replay contains disconnect/reconnect where applicable, actions, forfeit, and final `match_finished` event |

## Evidence to record

For each check, record pass/fail, Android model + OS version, app commit above, approximate local time, and a screenshot of the relevant match/result screen. For AND-05 and AND-06, record the disconnect/reconnect/forfeit messages on Device A. Redact room codes and player tokens before sharing logs.

## Release-gate rule

The automated Worker Durable Object test already exercises the full 45-second expiry and replay persistence, and Flutter CI verifies analysis, tests, and release APK compilation. **Do not mark Online Release closed until AND-01 through AND-07 pass on two real Android devices.** Any failure must be fixed and re-run on a new candidate build.