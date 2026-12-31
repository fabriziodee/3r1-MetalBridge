<div align="center">

# 3r1 MetalBridge

Native Metal launcher for Apple Silicon, with VIctory built in.

**[Download 0.5.0 preview for macOS](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.5.0/3r1-MetalBridge-0.5.0-macOS-arm64.zip)** · [Release notes](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.5.0) · [Italiano](README.it.md)

macOS 27 or later · VIctory 0.6.0 · Six interface languages

![3r1 MetalBridge showing the Speed preset and a partially filled shader progress bar](docs/images/shader-preparation.jpg)

<sub>Launcher preview with example paths and shader counts.</sub>

</div>

## Quick start

1. Extract the ZIP and open **3r1 MetalBridge.app** on an Apple Silicon Mac.
2. Get the [Apple Game Porting Toolkit](https://developer.apple.com/games/game-porting-toolkit/) 4.0 beta 4 or later DMG. Choose **Install included engine** and select the DMG.
3. Choose the executable from your game installation, then click **Check** and **Play**.

**Speed** is the default. Choose Balanced, Recommended, Quality or Custom when you want to adjust performance, resolution or scaling. The launcher follows the macOS language by default and has a manual language selector.

Select a prepared **ViceMac** checkout in the engine picker to use automatic Apple Silicon profiles, peripheral settings, and the Rush Hour native-FPS benchmark. See the [launcher guide](docs/macos-launcher.md#vicemac) and [native engine build](engine/README.md).

See the [1080p measurements and upstream review](docs/rush-hour-1080p.md) for the M1 Max results and verification scope.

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
