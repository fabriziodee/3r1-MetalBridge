# 3r1 MetalBridge Launcher

A native macOS app for starting a locally installed VIctory engine with the Speed profile on Apple Silicon.

## Quick start

1. Install the Xcode Command Line Tools if needed with `xcode-select --install`.
2. From the repository root, run `bash launcher/build.sh`.
3. Open `launcher/build/3r1 MetalBridge.app`. Choose the folder of your prepared VIctory engine and the executable of a title you are authorized to run.
4. Choose **Controller** or **Mouse e tastiera**, then select **Verifica** to check the engine and launch command. Use **Gioca** to start.

The app currently runs macOS 27 or later with an Apple Silicon engine that supplies the `target/engine/engine.json` manifest, ARM64 Wine and the runtime for the selected input. **Controller** uses ARM64EC. **Mouse e tastiera** uses x86-64 and `direct` input. Both use the native Metal backend. The reference engine for preflight is VIctory 0.6.0, commit `ff89b363769acb470ea652d3d30c1cc8a2444788`.

## Speed

Speed uses the engine's `zverdvd_eco` profile, renders at 896 × 504, outputs at 1664 × 936 and selects Series S. That configuration comes from the existing ZverDVD engine and profile. The launcher source and interface are part of MetalBridge. Engine components and title data come from the user's local installation.

On first play, MetalBridge copies the engine to its own Application Support folder and initializes a fresh Wine prefix. Allow disk space for the engine, Wine and shader cache. Previous saves remain in the original prefix. Start with a new save or import a backup into the MetalBridge prefix after Wine has initialized and the game is closed.

**Apri log** opens `~/Library/Logs/3r1 MetalBridge`. **Verifica** uses the engine's dry-run mode to verify the components and arguments without starting the title. It does not initialize or test a Wine prefix. The app and both CLI preflight paths were verified on an M1 Max with a synthetic title path. Gameplay performance through this app still needs a comparable run.

## CLI preflight

```bash
bash launcher/metalbridge.sh check "/path/to/engine" "/path/to/game.exe" mouse
```

Use `controller` for ARM64EC. Files remain local; the repository contains the app and build scripts.
