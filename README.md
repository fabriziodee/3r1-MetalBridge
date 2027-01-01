<div align="center">

# 3r1 MetalBridge

Native Metal launcher for Apple Silicon, with VIctory built in.

**[Download 0.6.0 for macOS](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.6.0/3r1-MetalBridge-0.6.0-macOS-arm64.zip)** · [Release notes](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.6.0) · [Italiano](README.it.md)

macOS 27 or later · VIctory 0.6.0 · Six interface languages

![3r1 MetalBridge showing the Speed preset and a partially filled shader progress bar](docs/images/shader-preparation.jpg)

<sub>Launcher preview with example paths and shader counts.</sub>

</div>

## Quick start

1. Extract the ZIP, move **3r1 MetalBridge.app** to **Applications**, and open it on an Apple Silicon Mac.
2. Get the [Apple Game Porting Toolkit](https://developer.apple.com/games/game-porting-toolkit/) 4.0 beta 4 or later DMG. Choose **Install included engine** and select the DMG.
3. Choose the executable from your game installation, then click **Check** and **Play**.

**Speed** is the default. Choose Balanced, Recommended, Quality or Custom when you want to adjust performance, resolution or scaling. The launcher follows the macOS language by default and has a manual language selector.

For **MetalBridge native**, prepare the compatible ViceMac checkout, follow the engine build instructions, then select that folder in the engine picker. Choose your local game executable and click **Check** to verify the engine, resolution, upscaler and frame generation. [Launcher guide](docs/macos-launcher.md#vicemac) · [Native engine build](engine/README.md)

## Presets and engine settings

The native engine offers Apple Silicon **Base**, **Pro**, **Max**, and **Ultra** profiles and automatic selection. Use **Settings** for video, controls and peripherals, and **All engine parameters** to find and override engine switches. **Preset Library** saves named copies and imports or exports portable JSON. [Community presets](presets/community/)

## Share a Rush Hour result

1. Select the rebuilt native engine. Set **Rush Hour standard**, **150 s**, and **1080p**. Verify 1280 × 720 internal, MetalFX Temporal, SDR and frame generation off.
2. After the run, open the report folder in MetalBridge. Use `evidence.json` when the launcher confirms a comparable result.
3. Use the benchmark issue form to share your chip, memory, OS, engine revision, settings and results. The same form accepts other benchmarks when you include the route, duration and steps to reproduce them. You can also attach an exported preset. [Submit a benchmark](https://github.com/fabriziodee/3r1-MetalBridge/issues/new?template=benchmark.yml)

MetalBridge 0.6.0 recorded **16.48 native FPS** in a comparable M1 Max run
with experimental mesh draw pairing enabled. [Measurements and test conditions](docs/rush-hour-1080p.md)

## Shader preparation

Turn on **Prepare shaders before playing** to build the cache before launch. The bar shows how many shader containers VIctory has processed in the last reported file. It animates while it waits for the first count. The launcher also shows elapsed time and the age of the last log update. After one minute without a log update, it highlights the wait.

## Speed performance

**27.1 FPS median with frame generation off** in one earlier local Speed session using the same VIctory 0.6.0 engine.

| Test configuration | Value |
| --- | --- |
| Mac | MacBook Pro, Apple M1 Max, 32 GB |
| Graphics | Native Metal, Speed profile, 1664 × 936 output |
| Sampling | 348 readings from the engine at roughly five-second intervals |
| Frame generation | Off |

## Documentation

[Launcher guide](docs/macos-launcher.md) covers setup, controls, presets, local saves and building from source. [VIctory credits and corresponding source](launcher/vendor/victory/README.md) cover the included engine. Apple components are imported locally from the selected DMG.

[GPL-3.0 license](LICENSE) · [Contributing](CONTRIBUTING.md)
