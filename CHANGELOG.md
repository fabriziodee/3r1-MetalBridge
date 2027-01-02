# Changelog

## 0.7.0 — Build 15 (unreleased)

### Launcher
- Updated 3r1 MetalBridge product branding.
- Added experimental MultiFrame factor selection.
- Added independent presentation resolution controls.
- Updated persistent savegame management.
- Extended ARM64 benchmark integration.
- Updated six localization catalogs.

### Engine development
- Recovered MultiFrame backend source candidate.
- Preserved local runtime and input modifications.
- Added an Eco Speed mouse and keyboard parameter profile.
- Preserved experimental switches and existing fallback paths.

### Validation
- Local preset matrix and localization checks passed.
- Recovered source backup checksums passed.
- Engine binary comparison completed.
- Corresponding-source verification, clean rebuild,
  final gameplay validation and independent reproduction remain open.

## 0.6.1

- Added opt-in pairing for compatible indirect mesh draws on Metal 4.
  The original clamp, count buffers and work budget still govern every record.
- Extended the depth equivalence test to indirect pairing, empty grids and
  overflow fallback.
- Updated the launcher screenshot in both README files.

## 0.6.0

- Added a named preset library with local saving and portable JSON sharing.
  The launcher includes Apple Silicon Base, Pro, Max and Ultra profiles,
  engine overrides and peripheral settings.
- Added the full 150-second Rush Hour route with the reference pistol and combat
  verification. Comparable native runs export presentation timing and hardware
  metrics.
- Added the opt-in Metal 4 experiment for eligible direct, depth-only mesh
  draw pairs on Apple GPU families 7 and 8.
- Added the benchmark submission form and a community preset directory.

## Documentation — 2026-12-06

- Consolidate bilingual README, source navigation, research status and measurable roadmap gates.
- Distinguish Wave 15.1 on main, Wave 16 draft and the reported fresh-build dependency blocker.
- Documentation only; no new runtime, GPU or gameplay result claimed.

## 4 December 2026

- Recovered the existing Wave 14.1 runtime and documented operator-observed HD gameplay on M1 Max; no new build or 30 FPS claim.
- Recuperato il runtime Wave 14.1 esistente e documentato il gameplay HD osservato su M1 Max; nessuna nuova build né dichiarazione di 30 FPS.
- Respect explicit runtime configuration when discovering the consolidated local layout.

- Added the isolated Wave 14.1 macOS profile, opt-in pipeline collection and prewarm, and a device-removal check in the fence wait. [Wave 14.1 guide](docs/graphics-wave14.md).
- Aggiunti il profilo macOS isolato Wave 14.1, la raccolta e il prewarm facoltativi e il controllo della rimozione del dispositivo durante l'attesa della fence.

## 2 December 2026

- Recorded the local Graphics V10.24.1 recovery, visible world smoke test and initial CPU/Metal capture on M1 Max. [Checkpoint](docs/graphics-v10-24-1-m1-max-2026-12-02.md).
- Registrati il ripristino locale Graphics V10.24.1, la prova visiva e le acquisizioni iniziali CPU e Metal su M1 Max.
