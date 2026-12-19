# X12O — Development Environment Audit
## STEP 06 · GDD v2.0 · Baseline-1

**Status: REMOTE-RUNTIME AUDIT + WORKSTATION CHECKLIST.** This report does not claim access to the user's personal computer. The only machine inspected directly was the isolated execution container available to this assistant. No software was installed, no system settings were changed, and no Unity project was created.

## 1. Executive result

The inspected execution container is not a usable Unity workstation. It runs Debian 13 x86_64 with approximately 5.8 GiB RAM and 30 GiB free overlay storage. Unity Hub, Unity Editor, .NET SDK, C# compilers, and desktop IDE commands were not found. Git 2.47.3 and Python 3.13.5 are present. GitHub CLI is absent; repository work can still be performed through the connected GitHub integration.

**Important:** These are facts about the isolated container only. They do not establish whether the user's own computer has any of these tools.

## 2. Directly inspected environment

| Check | Observed result | Scope |
|---|---|---|
| Operating system | Debian GNU/Linux 13 (trixie), x86_64, Linux kernel 6.18.64 | Assistant execution container |
| Unity Hub | Command not found | Container only |
| Unity Editor | Command not found | Container only |
| .NET SDK | `dotnet` command not found | Container only |
| C# compiler | `csc` and `mcs` not found | Container only |
| IDE | `code` and `codium` not found | Container only |
| Git | 2.47.3 | Container |
| GitHub CLI | `gh` command not found | Container |
| Python | 3.13.5 | Container |
| Memory | 5.8 GiB total, about 4.7 GiB available at inspection | Container |
| Storage | 32 GiB overlay filesystem, about 30 GiB available | Container |
| Unity Test Framework | Cannot be checked without Unity Editor/project | Not verified |
| Xcode / Android SDK | Not inspected as installed desktop toolchains; container is not user's workstation | Not verified |

## 3. Project requirements and recommendation

GDD v2.0 requires Unity 6 + URP and targets iOS first, then Android. For a new production-oriented project, use a pinned Unity 6 LTS editor patch rather than a floating/latest alias. As of 2026-12-19, Unity's official release information identifies Unity 6.7 LTS as the current LTS family; the archive lists editor patch 6000.6.12f1 dated 2026-12-03. Recommended candidate: **Unity Editor 6000.6.12f1 (Unity 6.7 LTS)**, subject to a clean installation and platform/toolchain verification on the actual workstation.

URP is supported by Unity 6 and is distributed as a Unity package. Use the URP package version offered/verified for the exact pinned Editor version through Package Manager; do not independently guess a package version. Commit the resulting Packages/manifest.json and packages-lock.json when a project is eventually created.

## 4. Workstation suitability

A practical development workstation target (recommendation, not a claim about the user's device):
- 64-bit supported Windows 11 or a currently supported macOS release; Linux may support Editor workflows but does not satisfy the planned local iOS build requirement.
- Modern 6+ core CPU and a GPU with current graphics drivers / Metal or DirectX 11/12 support.
- 16 GiB RAM minimum practical target; 32 GiB recommended for Unity, IDE, browser, asset tools and Android tooling together.
- SSD with at least 100 GiB free before installing editor modules, Android toolchains, caches and project assets; more is preferable for 3D assets.
- Stable internet for Editor/module/package downloads.
- For local iOS builds: a compatible Mac and Xcode version supported by the selected Unity patch, plus Apple developer signing setup when device distribution is needed.
- For Android builds: Unity Android Build Support module with SDK, NDK and OpenJDK versions supplied/validated by Unity Hub for that Editor release.

These are planning targets. Exact minimum OS/CPU/GPU requirements must be checked against Unity's system-requirements page for the chosen patch and the host's architecture.

## 5. Required local verification

On the user's workstation, collect:
- OS name/version, CPU architecture, CPU model, RAM and GPU model/driver.
- Free disk space on the intended Unity project volume.
- Unity Hub version and installed Editor versions.
- Editor's exact full version string from Unity Hub or Help/About.
- Installed modules: iOS Build Support (Mac), Android Build Support (SDK/NDK/OpenJDK).
- URP package version in Package Manager (once a test project is authorized).
- .NET SDK output from `dotnet --list-sdks` and `dotnet --info`.
- IDE and C# extension versions.
- Git version; GitHub CLI is optional because the repository is accessible through GitHub integration.
- Xcode version via `xcodebuild -version` on Mac; Android SDK/adb availability if Android is targeted.
- Unity Test Framework package availability after Editor/project setup.

## 6. No-change record

No installer was downloaded or run. No PATH, environment variable, package manager, registry, Xcode, Android SDK, Unity preference, Git setting or repository source was changed. No project or empty source tree was created.

## 7. Sources

- Unity 6 release support and LTS guidance: https://unity.com/releases/unity-6/support
- Unity Editor archive and exact patch releases: https://unity.com/releases/editor/archive
- Unity 6.7 LTS announcement (2026-12-09): https://unity.com/blog/unity-6.7-lts-is-now-available
- Unity 6 system requirements: https://docs.unity3d.com/Manual/system-requirements.html
- Unity URP package documentation: https://docs.unity3d.com/Manual/com.unity.render-pipelines.universal.html
- Microsoft .NET release support: https://learn.microsoft.com/dotnet/core/releases-and-support

**Conclusion:** The assistant container cannot build or run X12O in Unity. The user's actual workstation remains unverified. Complete the local inventory before installation or project creation.
