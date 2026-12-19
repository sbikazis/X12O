# X12O — Required Development Tools
## STEP 06 · GDD v2.0 · Baseline-1

**Status: REQUIREMENTS AND INSTALLATION CHECKLIST.** No tools were installed as part of this step.

## 1. Core tools

| Tool | Required? | Recommended baseline | Notes |
|---|---|---|---|
| Unity Hub | Yes | Current stable Unity Hub | Installs/manages the pinned Editor and modules |
| Unity Editor | Yes | **6000.6.12f1 — Unity 6.7 LTS candidate** | Pin exact patch in project metadata/CI |
| URP | Yes | Version verified by that Editor's Package Manager | Do not guess or independently upgrade core render packages |
| C# IDE | Yes | VS Code + C# tooling, or JetBrains Rider | Choose one primary IDE; configure Unity external editor |
| .NET SDK | Required for standalone simulation build/test workflow | **.NET 10 SDK (LTS)** candidate | Use only after validating the selected simulation target framework; server runtime is still a separate ADR |
| Git | Yes | Current stable Git | Source control and branches |
| GitHub CLI | Optional | Current stable `gh` | Not required while connected GitHub integration covers repository operations |
| Unity Test Framework | Yes for Unity tests | Version verified for pinned Editor | EditMode and PlayMode tests |
| .NET test tooling | Yes for portable C# tests | `dotnet test` / test SDK compatible with pinned .NET SDK | Headless deterministic simulation tests |
| Xcode | Yes for local iOS build | Version supported by pinned Unity Editor | macOS only; verify Unity's compatibility table |
| Android Build Support | Required for Android builds | Unity Hub module: SDK, NDK, OpenJDK | Prefer Unity-managed versions |
| Android device/emulator | Recommended | One physical test device plus emulator | Validate target performance and build behavior |
| Asset validation tools | As needed | Versioned import/validation scripts | Add only when asset pipeline is defined |

## 2. .NET and Unity boundary

Unity 6 exposes a .NET Standard 2.1 API compatibility profile. The proposed portable simulation should initially be evaluated for a Unity-compatible target such as `netstandard2.1`, while the standalone test/build environment can use a supported .NET SDK. The exact target framework and shared assembly strategy must be proven by a minimal compatibility test before being locked.

.NET 10 is the recommended LTS SDK candidate for new standalone tooling as of this audit. Do not target .NET 10-only APIs inside code that must run inside Unity's .NET Standard 2.1 profile. Do not infer that the future authoritative server must run .NET 10: server runtime/hosting remains an architecture decision.

## 3. IDE recommendation

Choose one:
- **VS Code:** lightweight editor; install Microsoft's C# tooling and Unity integration/debugging extensions appropriate to the current extension ecosystem.
- **JetBrains Rider:** integrated Unity/C# workflow; commercial licensing may apply.

Do not plan around Visual Studio for Mac; it has been retired. Visual Studio on Windows remains an option if the workstation runs Windows and the selected Unity integration is supported.

## 4. Unity modules

Install only modules needed for target platforms:
- iOS Build Support on macOS for local iOS player builds.
- Android Build Support including Unity-matched SDK, NDK and OpenJDK.
- Windows/Mac/Linux desktop build modules only if required for development or CI.
- Documentation module is optional; online documentation is sufficient.

Use Unity Hub's module selector for the exact Editor patch. Avoid mixing manually installed SDK/NDK/JDK versions until a documented need exists.

## 5. Test stack

- Unity Test Framework for EditMode and PlayMode tests.
- .NET unit/property/golden-vector tests for portable deterministic simulation.
- Static analysis/formatting for C# as part of the eventual CI lane.
- Build verification for Unity Editor and target player platforms.
- Performance profiling on physical devices matching the GDD's 4GB RAM / 30 FPS target; a desktop Editor pass is not proof of mobile performance.

## 6. Installation order after user authorizes setup

1. Confirm host OS, CPU architecture, RAM, GPU and available SSD space.
2. Confirm host OS is supported by the chosen Unity Editor and can support iOS toolchain if iOS is built locally.
3. Install Unity Hub.
4. Install exact Unity Editor patch and only required platform modules.
5. Open a disposable authorized test project and verify URP package resolution.
6. Install/configure the selected IDE and C# extensions.
7. Install .NET 10 SDK only if the standalone simulation workflow requires it; verify target framework compatibility.
8. Verify Git and authentication to the repository; install GitHub CLI only if needed.
9. Run a small EditMode/PlayMode test and a headless .NET test.
10. Record exact versions in the repository before creating the real game project.

**No installation or system modification was performed by STEP 06.**
