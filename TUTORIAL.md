# 3r1 MetalBridge 0.7.0 — Build 15 tutorial

[Italiano](TUTORIAL.it.md) · [Testing](TESTING.md)

## Requirements and installation
1. Use an Apple Silicon Mac with macOS 27 or later.
2. Download the [complete application](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.7.0/3r1-MetalBridge-0.7.0-macOS-arm64.zip), verify its SHA-256 against the release manifest, extract it and move the app to Applications.
3. Obtain the [Apple Game Porting Toolkit](https://developer.apple.com/games/game-porting-toolkit/) 4.0 beta 4 or later DMG.
4. Open MetalBridge, choose Install MetalBridge ARM64 and select the DMG. Wait for installation and bridge verification.
5. Select the executable from your authorized installation. Choose Check, then Play.

## Engine and graphics
For Native, follow the [engine build guide](engine/README.md), select the prepared engine folder and run Check. Switch engines using the launcher controls. Start with Speed on ARM64 or the automatic Apple Silicon profile on Native. Use Custom to adjust internal and presentation resolutions independently. Start with frame generation off; then test experimental MultiFrame 2x, 3x or 4x where supported, with MetalFX Temporal. Check the resolved settings before playing. Compare rendered FPS separately from displayed FPS.

## Saves and shaders
Back up existing saves before changing engines. Use the launcher's save management and Data and saves controls to locate local state. Keep separate copies of imported saves; do not overwrite a working save without a backup. Enable Prepare shaders before playing and allow the initial preparation to finish. First-use pipeline compilation can still cause stalls.

## Troubleshooting
Use Check and Open logs before changing settings. Build 15 installation and Metal bridge startup succeeded locally despite a Wine WoW64 rundll32 c0000135 warning and missing dxc-d3dmetal warning. Their causes remain unresolved. If launch fails, preserve saves and caches and report the engine, chip, OS and sanitized error summary. Do not upload game data or proprietary assets.

See [benchmark instructions](BENCHMARKS.md), [testing](TESTING.md) and [launcher reference](docs/macos-launcher.md). Older reference examples may describe earlier releases; use the Build 15 controls for current setup.
