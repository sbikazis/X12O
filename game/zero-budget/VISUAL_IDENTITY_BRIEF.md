# X12O — Visual Identity Brief (Zero-Budget MVP)

- **Document ID:** ZBR-A08
- **Revision:** 0.1
- **Date:** 2026-12-19
- **Branch:** `zero-budget-redesign`
- **Status:** Provisional visual baseline; ready to guide a lightweight prototype, not yet implemented or user-reviewed
- **Parent documents:** `GDD_ZERO_BUDGET_v0.1.md`, `MVP_SCOPE_AND_ACCEPTANCE_CRITERIA.md`, `GAME_RULES_SPECIFICATION.md`, `UI_UX_SPECIFICATION.md`
- **Budget constraint:** USD 0 cash expenditure before first revenue
- **Rendering target:** Browser Canvas 2D with accessible HTML interface; no real-time 3D

> This brief defines an original visual direction for the four-region offline MVP. It is a production guide, not a claim that artwork, animation, or a visual prototype already exists. All visual choices below are provisional until reviewed in a running prototype.

---

## 1. Visual identity in one sentence

**X12O is a compact illustrated war-table brought to life:** a readable miniature frontier of stone, timber, banners, machinery, and disciplined squads, presented with layered 2D shapes, restrained depth cues, and cinematic lighting accents—without attempting expensive 3D rendering.

The battlefield should feel like a physical strategic model that the player can understand immediately. Detail supports recognition and atmosphere; it must never obscure ownership, routes, unit roles, health, capture, or target selection.

### 1.1 Design principles

1. **Readable before decorative:** gameplay state wins over texture, ornament, particles, and dramatic lighting.
2. **Distinctive silhouettes:** Core, Farm, Workshop, Outpost, Guard, Ranger, and Raider must be recognizable at small scale and in monochrome.
3. **Layered 2D depth:** use shadows, stacked planes, scale, overlap, highlights, and simple perspective—not 3D meshes or camera simulation.
4. **Controlled detail:** large forms carry identity; small details are optional decoration and may be omitted on low-performance devices.
5. **Symmetry without sameness:** both sides share the same functional shapes and visual clarity, while side colors and banner marks distinguish ownership.
6. **One visual language:** map, entities, HUD icons, selection rings, and feedback share consistent line weight, corner language, and lighting.
7. **Originality:** no copying recognizable characters, faction marks, card frames, UI layouts, maps, or signature effects from another game.

## 2. Art direction: 2D/2.5D illustrated tactical diorama

### 2.1 Chosen treatment

- Main battlefield: flat 2D Canvas scene with layered, gently angled region platforms.
- Terrain: broad color fields, a few large terrain silhouettes, sparse edge decoration, and simple texture marks.
- Entities: compact illustrated tokens with strong outlines, a readable top/front plane, and a soft ground shadow.
- Buildings: small architectural miniatures with distinct rooflines and one identifying functional symbol.
- Lighting: one consistent upper-left light direction; highlights and shadows are painted/vector shapes, not dynamic lights.
- Depth: foreground overlap and modest scale variation only where it does not imply incorrect movement or range.
- Camera: fixed full-map composition. No free rotation, perspective switching, or 3D camera in the MVP.

Avoid photorealism, high-frequency textures, tiny decorative writing, heavy bloom, complex shaders, and perspective tricks that make adjacency or region ownership ambiguous.

### 2.2 Shape grammar

| Visual purpose | Shape language |
|---|---|
| Stable / protected | Broad base, square or rounded-square mass, double border |
| Mobile / tactical | Compact body, forward-facing wedge, clear directional accent |
| Ranged / scouting | Narrow profile, long sightline motif, eye/arc symbol |
| Fast / raiding | Forward-leaning silhouette, angled fins or scarf/banner |
| Production | Repeated vertical elements, gear/stack motif, warm work-light |
| Territory / ownership | Region perimeter, banner tab, patterned border |
| Warning / danger | Broken edge, sharp notch, pulsing outline used sparingly |
| Selection | High-contrast continuous ring plus corner brackets; never color alone |

Line weights should scale with the object: bold outer silhouette, medium structural seams, very few fine details. Tiny objects should lose detail rather than lose outline clarity.

## 3. Battlefield and four-region composition

### 3.1 Map layout

Use a compact diamond/war-table arrangement with four large, clearly separated region platforms:

- **R0 — Player Home:** left side of the battlefield.
- **R1 — West March:** upper-middle contested region.
- **R2 — East March:** lower-middle contested region.
- **R3 — Rival Home:** right side of the battlefield.

Draw exactly the A04/A07 connection graph:

- R0–R1
- R0–R2
- R1–R2
- R1–R3
- R2–R3

There must be two visually distinct routes from one home to the other. The R1–R2 connection is a cross-link between the forward regions, not a replacement for either route. Paths must terminate clearly inside region boundaries and remain visible beneath units and effects.

### 3.2 Region platform design

Each region is a large rounded polygon/island with:
- A strong outer contour.
- A muted interior ground plane.
- One or two large terrain landmarks, never enough to disguise the platform.
- A visible owner banner/tab anchored to a consistent edge.
- Optional two-slot build markers when the region is selected and the player is allowed to see them.
- Separate visual layers for route, ground, structures, squads, selection, and feedback.

Do not use terrain decoration to imply extra paths, cover bonuses, movement blockers, or resource bonuses that are not defined in A04. The MVP has one map; terrain art is decorative unless a future rules revision explicitly gives it gameplay meaning.

### 3.3 Ownership and capture

Ownership must be communicated redundantly:
- Side color on the perimeter/banner.
- Side-specific geometric emblem.
- Text label or accessible state in the region panel.
- Distinct neutral and contested patterns.

Capture progress uses a clearly visible perimeter arc or segmented bar with a numeric/accessible text equivalent. Contested state overlays a split/hatched pattern and a concise “Contested” label. Progress must reflect simulation state; animation may interpolate display only and must never calculate capture.

## 4. Faction identity and color system

### 4.1 Side identity

Use neutral, non-national, non-religious faction identities. Avoid flags, real-world military insignia, political symbols, or culturally loaded emblems.

- **Player side — Cobalt / Azure:** angular split-chevron emblem.
- **AI side — Ember / Vermilion:** opposing offset-chevron emblem.
- **Neutral — Stone / Sand:** hollow diamond emblem.
- **Contested — alternating side marks:** split hatch/diagonal pattern and text.

The emblems are abstract geometric marks created specifically for X12O. Both factions use the same equipment silhouettes and rules; side identity must not suggest different unit strength.

### 4.2 Provisional palette

| Token | Hex | Use |
|---|---|---|
| Background / deep slate | `#171D27` | Main canvas surround and deep UI surfaces |
| Panel / slate | `#252F3D` | HUD panels and command dock |
| Raised surface | `#354355` | Cards, selected panels, platform shadows |
| Stone light | `#D8D0BE` | Neutral terrain, labels on dark surfaces |
| Ground / sand | `#9D8968` | Map ground and neutral details |
| Player cobalt | `#4C8DDB` | Player perimeter, banner, markers |
| Player pale | `#B9D8F6` | Player highlights and text accents |
| Rival ember | `#D96B4F` | Rival perimeter, banner, markers |
| Rival pale | `#FFD0B8` | Rival highlights and text accents |
| Provisions | `#D9B45B` | Resource icon and production feedback |
| Materials | `#91A6B8` | Resource icon and production feedback |
| Success | `#69B78A` | Accepted/completed feedback |
| Warning | `#E5B45D` | Caution and contested warning |
| Critical | `#E36D70` | Threat, defeat, invalid target |

These values are starting tokens, not verified contrast claims. Before release, check text and icon contrast against every surface. Never encode ownership, affordability, or danger by hue alone; pair color with emblem, shape, label, border style, or pattern.

## 5. Core and structure designs

All structures use a consistent small diorama base, a bold outer silhouette, a single side banner, and one readable function symbol. They should remain recognizable at approximately 48–72 CSS pixels in the battlefield view.

### 5.1 Core — empire command center

- Silhouette: a compact central keep/monolith with a tall central spine and two lower side buttresses.
- Identity: a luminous geometric core window (simple diamond or hexagonal aperture), not a copied fantasy crystal design.
- Base: broad, layered stone foundation with a clear perimeter.
- State variants: protected (closed outer frame), exposed (open/bright central aperture), damaged (reduced glow and visible cracks as simple overlays), defeated (dimmed and crossed-out state marker).
- HUD icon: same central-spine silhouette simplified to one-color vector.
- Health: always show a numeric value and bar; do not rely on cracks or glow to communicate exact HP.

### 5.2 Provision Farm

- Silhouette: low timber/stone storehouse with two crop rows or a compact grain canopy.
- Function cue: grain bundle / sheaf icon.
- Palette accent: provisions gold.
- States: construction scaffold, working (subtle crop/flag motion), disabled (desaturated with pause mark), destroyed (removed or non-interactive ruin marker only if A04 state requires it).

### 5.3 Workshop

- Silhouette: squat workshop with a tall chimney/vent and a broad roof, plus one visible gear/hammer motif.
- Function cue: gear or crossed tool icon.
- Palette accent: materials blue-grey.
- States: construction scaffold, working (small periodic spark/steam puff at low frequency), disabled (desaturated with pause mark), destroyed according to authoritative state.

### 5.4 Outpost

- Silhouette: narrow watchtower on a raised base, with a roof cap and a visible signal pennant.
- Function cue: watch-eye / signal arc icon.
- Palette accent: player/rival ownership trim, not a separate resource color.
- States: construction scaffold, active (slow pennant movement or signal pulse), disabled/destroyed only as specified by simulation state.

The three structures must differ in silhouette even when rendered as single-color flat shapes. No upgrade tiers or additional building types are introduced by this brief.

## 6. Squad visual language

Squads are compact battlefield tokens rather than detailed individual soldiers. Each token includes a distinct body silhouette, a small side banner/mark, a role emblem, and a health indicator when selected. Do not use real-world uniforms, flags, or weapon-specific visual detail as a defining feature.

### 6.1 Guard — frontline defender

- Silhouette: broad, low, shield-like body with a stable vertical stance.
- Role mark: solid shield with a central notch.
- Visual posture: planted feet, compact outline, broad shoulder/upper profile.
- Motion: steady short step/bob while moving; brief brace pose when holding or defending.
- Read at small scale: widest and most stable of the three roles.

### 6.2 Ranger — ranged/scouting specialist

- Silhouette: narrow, upright profile with a clear extended sightline/arc motif.
- Role mark: eye above a short horizontal line or a simple three-ray sight symbol.
- Visual posture: slightly elevated head/hood shape and lighter body mass.
- Motion: measured step; short scan/sweep accent when recon-related information is active.
- Read at small scale: tallest/slimmest role; never depend on tiny equipment details.

### 6.3 Raider — mobile pressure unit

- Silhouette: forward-leaning wedge with a split rear banner or angled shoulder line.
- Role mark: double forward chevron.
- Visual posture: low, dynamic, compact.
- Motion: quicker but restrained travel bob; brief directional lean when receiving an order.
- Read at small scale: strongest forward angle and most asymmetric silhouette.

All roles share the same side-identity color/emblem treatment. Role identity is conveyed by silhouette and role mark, not by side color. Health, selection, and status effects remain separate overlays.

## 7. Ability and interface iconography

Create a consistent family of simple vector icons on a shared grid, preferably 24×24 units with a 2-unit nominal stroke and rounded joins. Use filled shapes only where they improve recognition at small sizes.

| Ability | Icon concept | Feedback motif |
|---|---|---|
| Rally | Three converging chevrons | Short outward pulse around friendly target |
| Fortify | Shield inside a square frame | Brief double outline / brace |
| Recon | Eye with three short rays | Expanding scan arc, then stable revealed marker |
| Disrupt | Broken ring with a central notch | Short interference ripple on valid target |

UI icons should be authored as original SVG or simple Canvas paths. Provide a text label beside every essential icon. Resource icons: sheaf for Provisions, stacked plates/blocks for Materials. Command icons: route arrow for Move, target reticle for Attack, anchored shield for Hold/Defend, return chevron for Retreat.

Avoid emoji as final production icons; they may be used as temporary development placeholders only.

## 8. Typography and UI tokens

### 8.1 Typography

- Prefer a clear, neutral sans-serif with broad Latin and Arabic glyph coverage.
- Use the system stack first (for example: system UI sans-serif fallbacks) to avoid downloads, font licensing ambiguity, and extra payload.
- If a bundled font is later necessary, use only a verified open font license that permits embedding and redistribution; include the exact license file and attribution.
- Use tabular numerals for resources, timers, HP, and progress values where supported.
- Avoid condensed display faces, decorative fantasy fonts, all-caps paragraphs, and tiny labels.
- Arabic localization must be tested for right-to-left layout, shaping, line height, and mixed Latin/numeric strings before release.

### 8.2 UI component styling

- Panels: deep slate surfaces with clear 1px border and restrained corner radius.
- Buttons: strong text label, consistent height, distinct enabled/disabled/focused states.
- Primary action: player cobalt accent; destructive/critical action: critical token plus explicit text.
- Selected tab: filled surface plus underline or corner marker.
- Focus: high-contrast double outline visible on keyboard navigation.
- Disabled control: muted surface plus readable reason; do not communicate disabled state only by opacity.
- Avoid glassmorphism, heavy gradients, excessive shadows, and decorative frames that reduce available battlefield area.

The A07 layout remains authoritative for screen composition and interaction. A08 defines visual treatment only; it does not add controls or change rules.

## 9. Motion, animation, and visual effects

Motion is short, purposeful, and optional. It communicates state transitions; it never determines game state.

| Event | Visual treatment | Provisional duration |
|---|---|---:|
| Squad moves | Position interpolation and small directional bob | 120–220 ms display easing per update |
| Region selected | Outline brightens and corner brackets appear | 100–160 ms |
| Capture progress | Perimeter segment fills from simulation progress | Continuous, low-motion |
| Capture completed | Banner settles into new side pattern; concise confirmation | 250–400 ms |
| Construction | Scaffold overlay resolves into building silhouette | One short transition at completion |
| Recruitment completed | New squad token appears with brief scale settle | 160–240 ms |
| Accepted command | Small confirmation tick/outline | 120–180 ms |
| Rejected command | Brief non-shaking outline and reason text | 120–180 ms |
| Ability activation | One clear pulse/ring or scan arc | 250–500 ms |
| Combat hit | Small flash and short impact marker; no screen shake by default | 80–140 ms |
| Core exposed | Persistent clear state marker, not a repeated flashing alarm | Until state changes |

Durations are presentation estimates only. Simulation remains fixed-step and authoritative. Avoid continuous particles, large explosions, full-screen flashes, camera shake, excessive screen movement, and looping motion that competes with unit selection.

### 9.1 Reduced-motion mode

- Disable or shorten non-essential easing, bobbing, scan sweeps, and pulses.
- Replace moving capture effects with static numeric/progress changes.
- Preserve all gameplay feedback through text, shape, and state labels.
- Never hide an important state transition solely inside an animation.

## 10. Asset production plan — USD 0

### 10.1 Production order

1. **Pass 0 — geometric prototype:** use Canvas primitives, flat region fills, simple paths, and labeled role/building tokens. No bespoke illustration is required to validate rules.
2. **Pass 1 — identity kit:** create side emblems, role marks, resource icons, ability icons, selection rings, and state patterns as simple SVG/vector paths.
3. **Pass 2 — battlefield kit:** create four region platform variants using a shared base plus a small number of decorative landmarks.
4. **Pass 3 — entity kit:** create Core, Farm, Workshop, Outpost, Guard, Ranger, and Raider silhouettes, including selected/disabled/damaged states only where required.
5. **Pass 4 — motion kit:** add the small number of state-transition animations listed in Section 9.
6. **Pass 5 — polish and optimization:** reduce unnecessary detail, check small-size legibility, and profile asset loading/rendering on a low-end device.

### 10.2 Free tools and formats

- **Primary source format:** SVG for static vector artwork and icons; PNG only for raster-only details that genuinely need it.
- **Runtime:** Canvas 2D paths and compact local assets; no remote asset dependency during an offline match.
- **Authoring:** hand-authored SVG/Canvas paths in the repository, or a free/open-source vector editor such as Inkscape where a compatible version is available.
- **Raster editing:** use a free/open-source editor only if needed; do not make it a required part of the build pipeline.
- **Animation:** simple CSS/Canvas state transitions; avoid heavyweight animation runtimes.
- **Font:** system fonts by default; optional bundled font only after license and file-size review.

Tool availability on the owner's older macOS workstation is not assumed. The pipeline must remain usable through browser-based editing and GitHub-hosted workflows where practical. No installation is required for the MVP asset pipeline.

### 10.3 Asset inventory for MVP

| Asset group | Required MVP items | Initial implementation |
|---|---|---|
| Battlefield | 4 region platforms, 5 connection paths, 2 home markers, 2 forward markers | Vector primitives and labels |
| Side identity | Player emblem, rival emblem, neutral/contested patterns | Simple SVG/path |
| Core | One base silhouette, protected/exposed/damaged/defeated overlays | Layered vector shapes |
| Structures | Farm, Workshop, Outpost; construction and disabled overlays | 3 distinct silhouettes |
| Squads | Guard, Ranger, Raider; side marker; selected/health overlays | 3 role silhouettes |
| Resources | Provisions, Materials | 2 vector icons |
| Abilities | Rally, Fortify, Recon, Disrupt | 4 vector icons |
| Commands | Move, Attack, Hold/Defend, Retreat | 4 vector icons |
| Feedback | Accepted, rejected, warning, critical, capture progress | Reusable shapes and text |
| UI | Panels, buttons, tabs, focus rings, status bars | CSS/HTML tokens |

No additional unit types, buildings, map regions, skins, portraits, card art, or decorative background scenes are part of A08's MVP asset list.

## 11. Performance and rendering constraints

The visual system must suit low-end hardware and a browser-first product:

- Canvas 2D only; no WebGL requirement, real-time 3D, physics engine, or shader dependency.
- Draw large terrain shapes once where possible; avoid rebuilding static paths every frame.
- Use a small palette and reusable vector paths.
- Keep the number of simultaneous animated objects and effects low.
- Prefer sprite/vector reuse over many unique large raster textures.
- Avoid large texture atlases, high-resolution full-screen backgrounds, and unnecessary transparency layers.
- Use device-pixel-ratio scaling conservatively; provide a quality setting if high-DPI rendering becomes expensive.
- Keep UI text and essential controls in HTML for crisp rendering and accessibility.
- No external image/font requests during a local offline match.
- The visual layer may interpolate between authoritative simulation states but may not alter timing, positions, collision, range, ownership, or outcomes.

A07's performance and viewport requirements remain in force. Performance must be measured in the browser prototype; this brief does not claim a frame-rate result.

## 12. Accessibility and visual QA

### 12.1 Accessibility rules

- Color is never the sole carrier of side, ownership, health, selection, warning, or ability state.
- Side identities always pair color with a unique geometric emblem and/or pattern.
- Role identities remain distinguishable in grayscale and at small scale.
- Provide text labels or accessible names for all essential icons and controls.
- Maintain keyboard focus visibility and readable disabled reasons.
- Support reduced motion.
- Check contrast for text, icons, focus rings, and state borders.
- Do not use rapid flashing or full-screen flashes.
- Ensure Arabic and English labels fit without clipping; verify RTL layout before release.

### 12.2 Art acceptance criteria

A visual asset or screen is accepted only when:
1. Its gameplay purpose is recognizable without reading decorative detail.
2. Core, Farm, Workshop, Outpost, Guard, Ranger, and Raider are distinguishable by silhouette alone.
3. Player, rival, neutral, and contested states remain distinguishable in grayscale.
4. The four-region graph and all five routes remain unambiguous at the A07 reference viewports.
5. Region ownership, capture, selection, and Core vulnerability are not communicated by color alone.
6. The artwork does not imply gameplay rules that are absent from A04/A05.
7. Essential labels remain legible at 1280×720 and 390×844.
8. Reduced-motion mode retains all essential information.
9. No asset contains unlicensed material or copied recognizable game-specific expression.
10. Asset size and draw complexity remain within the measured browser performance budget.

### 12.3 Visual QA checklist

- Inspect battlefield at 100%, 75%, and mobile-width scale.
- Inspect all entities on light, dark, neutral, and side-colored backgrounds.
- Inspect grayscale and common color-vision-deficiency simulations.
- Check silhouette recognition with labels hidden.
- Check ownership and contested state with colors removed.
- Check selected, hovered, disabled, damaged, exposed, and defeated states.
- Check text scaling, keyboard focus, RTL, and reduced motion.
- Compare Canvas rendering against authoritative simulation snapshots; visual interpolation must not drift from the displayed state.
- Record performance on the weakest available supported browser/device; reduce decoration before reducing text or gameplay clarity.

## 13. Intellectual property and licensing policy

- All signature X12O artwork, emblems, maps, icons, unit silhouettes, UI compositions, and effects must be original or assembled from basic geometric primitives.
- Do not trace, redraw, imitate, or closely reproduce another game's characters, factions, logos, maps, card frames, interface layout, signature effects, or recognizable visual motifs.
- Genre-level inspiration (for example, readable strategy tokens, compact battle maps, or illustrated miniatures) is acceptable; distinctive expression is not.
- Do not use extracted assets, screenshots, concept art, game fonts, sound effects, or logos from commercial games.
- External assets may be used only if the exact asset license permits the intended commercial use, modification, redistribution, and web embedding. Keep the source URL, creator, license name/version, attribution text, and any modification notes in an asset register.
- Prefer CC0, public-domain material, or clearly compatible permissive licenses. Do not assume that “free download,” “free for personal use,” or an asset-store listing means commercial use is allowed.
- For fonts, verify the exact license and include required notices. System fonts remain the default.
- Do not include assets with unclear ownership, missing license evidence, non-commercial-only restrictions, or incompatible attribution conditions.
- If a license cannot be verified, do not ship the asset.
- Maintain `game/zero-budget/ASSET_LICENSE_REGISTER.md` when the first external asset is considered; no external asset is required for the geometric MVP prototype.

## 14. Governance and relationship to other specifications

- A08 controls visual identity and asset production only.
- A03 controls MVP content limits and acceptance gates.
- A04 controls authoritative gameplay rules, graph, ownership, and entity behavior.
- A05 controls ability targeting and effects.
- A07 controls screen layout, controls, interaction, and accessibility behavior.
- If an illustration conflicts with a gameplay rule, the gameplay specification wins and the illustration must change.
- Numeric simulation values and all visual animation durations remain provisional until measured.
- Any future visual expansion must preserve the $0 constraint and must not add MVP content by implication.

## 15. Completion status

**A08 document: Complete as a provisional design deliverable.**

**Not yet completed:** visual prototype, asset implementation, contrast verification, low-end browser profiling, and user visual review.

**Next workstream:** B01 — Repository and package structure, isolating the new browser application while preserving all legacy NEXUS files and history.
