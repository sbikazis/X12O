# X12O — Development Tool Compatibility Matrix
## STEP 06 · GDD v2.0 · Baseline-1

**Status: RECOMMENDED BASELINE — VERIFY ON TARGET WORKSTATION.** This is a compatibility plan, not proof that tools are installed or that the final Unity project has been built.

## 1. Recommended version matrix

| Layer | Recommended baseline | Compatibility rule | Decision status |
|---|---|---|---|
| Unity Editor | **6000.6.12f1 (Unity 6.7 LTS)** | Pin exact patch; update only through reviewed change | Recommended candidate |
| Unity release track | Unity 6.7 LTS | LTS provides a stable support window; Unity says 6.7 LTS receives two years of support | Official current LTS |
| URP | Exact release resolved for Editor 6000.6.12f1 | Use Package Manager's verified package; core SRP packages track Editor release | Must verify when project exists |
| Unity API compatibility | .NET Standard 2.1 profile where suitable | Shared simulation code must avoid APIs unavailable to Unity target | Candidate; compile proof required |
| Standalone .NET SDK | .NET 10 SDK (LTS) | Keep SDK/tooling separate from Unity runtime/API profile | Recommended candidate |
| Server runtime | Not selected | Depends on ADR-001 and hosting decision | Open |
| IDE | VS Code + C# tooling OR JetBrains Rider | Choose one primary IDE and verify Unity debugging | User/workstation choice |
| Git | Current stable version | Git CLI required; version recorded in CI | Required |
| GitHub CLI | Optional | Connected GitHub integration can operate without local `gh` | Optional |
| Unity tests | Unity Test Framework compatible with pinned Editor | Package version resolved for Editor | Required for Unity tests |
| C# tests | .NET test SDK compatible with .NET 10 SDK | Headless deterministic tests | Required for simulation |
| iOS toolchain | macOS + Xcode supported by exact Unity patch | Unity/Xcode compatibility must be checked before iOS build | Required for local iOS |
| Android toolchain | Unity-managed Android SDK/NDK/OpenJDK modules | Use versions installed through matching Unity Hub Editor | Required for Android |

## 2. Compatibility constraints

1. Do not combine arbitrary Unity Editor and URP package versions. Let the pinned Editor resolve its compatible core render packages, then commit package manifest and lockfile.
2. Unity's .NET Standard 2.1 API profile is not equivalent to installing the latest .NET SDK. The simulation library must target APIs that are supported by the Unity runtime profile if one assembly is shared.
3. A standalone .NET SDK can build/test a portable library, but SDK presence does not prove that the resulting assembly runs inside Unity. Require a compile/import/runtime smoke test.
4. .NET 10 LTS is selected as the candidate SDK for standalone tools; the online server runtime remains unselected until ADR-001.
5. Use Unity Hub-managed Android toolchains for the chosen Editor to avoid SDK/NDK/JDK drift.
6. iOS builds require macOS/Xcode. A Windows/Linux-only workstation cannot perform the final local Xcode build.
7. IDE extensions change independently of Unity. Record versions and confirm debugging on the chosen Editor patch.
8. CI must pin Editor and SDK versions to match local development; do not use floating "latest" in release workflows.

## 3. Unity 6.7 LTS selection rationale

- Unity's official release page identifies 6.7 LTS as the current LTS release.
- Unity's announcement states the LTS release has a two-year support period.
- The official archive lists patch 6000.6.12f1 dated 2026-12-03, making it a concrete candidate to pin on 2026-12-19.
- The selected patch must still be validated against the user's OS/GPU, iOS Xcode version, Android modules and required packages before installation.

## 4. Known unresolved compatibility checks

- Actual user workstation OS/version, CPU architecture, RAM, GPU/driver and disk space.
- Exact URP package version resolved by Editor 6000.6.12f1.
- Exact Xcode version supported for iOS builds by this Editor patch.
- Exact Android SDK/NDK/OpenJDK revisions supplied by Unity Hub for this patch.
- Shared C# simulation target framework and API compatibility smoke test.
- IDE/extension compatibility and debugger verification.
- CI runner availability and license/build activation requirements.

## 5. Source references

- Unity 6 support/LTS: https://unity.com/releases/unity-6/support
- Unity Editor archive: https://unity.com/releases/editor/archive
- Unity 6.7 LTS announcement: https://unity.com/blog/unity-6.7-lts-is-now-available
- Unity 6 system requirements: https://docs.unity3d.com/Manual/system-requirements.html
- URP package docs: https://docs.unity3d.com/Manual/com.unity.render-pipelines.universal.html
- Unity .NET API compatibility profile: https://docs.unity3d.com/ScriptReference/ApiCompatibilityLevel.NET_Standard.html
- Microsoft .NET release support: https://learn.microsoft.com/dotnet/core/releases-and-support

**Compatibility conclusion:** Unity 6.7 LTS + its Editor-matched URP package + a .NET Standard 2.1-compatible simulation boundary + .NET 10 SDK for standalone tests is the recommended candidate stack. It is not yet validated on the user's workstation. Do not create the X12O Unity project until the host inventory and platform toolchains are confirmed.
