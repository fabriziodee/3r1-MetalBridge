<div align="center">

# 3r1 MetalBridge

MetalBridge launcher and engines for Apple Silicon.

**[Download 0.7.0 Build 15 for macOS](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.7.0/3r1-MetalBridge-0.7.0-macOS-arm64.zip)** · [Release notes](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.7.0) · [Italiano](README.it.md)

macOS 27 or later · Six interface languages

<table>
<tr>
<td align="center"><b>3r1 MetalBridge Native</b></td>
<td align="center"><b>3r1 MetalBridge ARM64</b></td>
</tr>
<tr>
<td><img src="docs/images/metalbridge-0.7.0-native.png" width="100%" alt="MetalBridge Native"></td>
<td><img src="docs/images/metalbridge-0.7.0-arm64.png" width="100%" alt="MetalBridge ARM64"></td>
</tr>
<tr>
<td><img src="docs/images/metalbridge-0.7.0-native-settings.png" width="100%" alt="Native settings"></td>
<td><img src="docs/images/metalbridge-0.7.0-arm64-settings.png" width="100%" alt="ARM64 settings"></td>
</tr>
</table>

<sub>3r1 MetalBridge 0.7.0 - Build 15</sub>

</div>

**[Installation tutorial](TUTORIAL.md) | [Technical tests](TESTING.md)**

## 0.7.0 — Release overview

**3r1 MetalBridge 0.7.0 Build 15** is available on GitHub Releases. Independent release validation remains ongoing.

- Independent rendering and presentation resolutions.
- Experimental 3r1 MetalBridge MultiFrame: 2x, 3x and 4x.
- Persistent savegame management.
- Mouse and keyboard performance profile with 17 integrated performance settings.
- ARM64 benchmark integration and reporting.
- Updated launcher interface in six languages.

### Local performance checkpoint

| Metric | Result |
| --- | --- |
| Hardware | Apple M1 Max, 32 GB |
| Preset | Eco Speed |
| Internal resolution | 960 x 540 |
| Output resolution | 1920 x 1080 |
| Frame generation | Off |
| Historical mean FPS | 27.58 |
| Lowest sampled window | 24.93 FPS |
| Sampled frames | 8,303 |
| Target | Sustained 30 FPS |

These are historical local development measurements,
not an independently reproduced benchmark of the final release.
Rush Hour results are measured separately.

The release includes ARM64 launcher and engine packages, a corresponding-source archive and SHA-256 manifests. Distribution metadata is available on the [release page](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.7.0). The archives have not been independently audited here.

[ARM64 engine](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.7.0/3r1-MetalBridge-Engine-0.7.0-arm64.tar.xz) · [Corresponding sources](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.7.0/3r1-MetalBridge-Engine-0.7.0-sources.tar.xz) · [SHA-256](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.7.0/SHA256SUMS.txt)

Local installation of Build 15 and the Metal bridge startup check succeeded. Wine reported a WoW64 rundll32 c0000135 warning and the absence of dxc-d3dmetal; their causes remain under investigation. Final gameplay endurance validation is pending.

[Development progress](PROGRESS.md) |
[Roadmap](ROADMAP.md)

## Independent evaluation

MetalBridge welcomes reproducible evaluation by the Apple Silicon community. Native rendering and interpolated presentation are reported separately. The Eco Speed checkpoint above must not be compared directly with the higher-resolution Rush Hour workload.

The release notes report 525 selected technical tests passed on the preceding rebuilt RC1 candidate; this is developer-reported validation, not an independent gameplay endurance result.

[Benchmark methodology](BENCHMARKS.md) · [Hardware validation](COMPATIBILITY.md) · [Release history](CHANGELOG.md) · [Release checksums](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.7.0/SHA256SUMS.txt)

## Quick start

1. Extract the ZIP, move **3r1 MetalBridge.app** to **Applications**, and open it on an Apple Silicon Mac.
2. Obtain the Game Porting Toolkit 4.0 beta 4 or later DMG. Choose **Install MetalBridge ARM64** and select the DMG. [Apple Game Porting Toolkit](https://developer.apple.com/games/game-porting-toolkit/)
3. Choose the executable from your game installation, then click **Check** and **Play**.

**Speed** is the default on MetalBridge ARM64. Choose Balanced, Recommended, Quality or Custom to adjust performance, resolution or scaling. The launcher follows the macOS language by default and has a manual language selector.

For **MetalBridge Native**, follow the engine build guide, then select the prepared folder. Choose **Check** to verify resolution, upscaler and frame generation. Once both engines are prepared, switch between them in the launcher with **Use MetalBridge ARM64** and **Use MetalBridge Native**. [Launcher guide](docs/macos-launcher.md#metalbridge-native) · [Native engine build](engine/README.md)

## Presets and engine settings

The native engine offers Apple Silicon **Base**, **Pro**, **Max**, and **Ultra** profiles and automatic selection. Use **Settings** for video, controls and peripherals, and **All engine parameters** to find and override engine switches. **Preset Library** saves named copies and imports or exports portable JSON. [Community presets](presets/community/)

## Share a Rush Hour result

1. Select the rebuilt native engine. Set **Rush Hour standard**, **150 s**, and **1080p**. Verify 1280 × 720 internal, MetalFX Temporal, SDR and frame generation off.
2. After the run, open the report folder in MetalBridge. Use `evidence.json` when the launcher confirms a comparable result.
3. Use the benchmark issue form to share your chip, memory, OS, engine revision, settings and results. The same form accepts other benchmarks when you include the route, duration and steps to reproduce them. You can also attach an exported preset. [Submit a benchmark](https://github.com/fabriziodee/3r1-MetalBridge/issues/new?template=benchmark.yml)

MetalBridge 0.6.1 recorded **16.25 native FPS** in a comparable M1 Max run
with direct and indirect mesh draw pairing enabled. [Measurements and test conditions](docs/rush-hour-1080p.md)

## Shader preparation

Turn on **Prepare shaders before playing** to build the cache before launch. The bar shows how many shader containers the engine has processed in the last reported file. It animates while it waits for the first count. The launcher also shows elapsed time and the age of the last log update. After one minute without a log update, it highlights the wait.

## Speed performance

**27.1 native FPS median** in one earlier local Speed session on the runtime included with MetalBridge ARM64.

| Test configuration | Value |
| --- | --- |
| Mac | MacBook Pro, Apple M1 Max, 32 GB |
| Graphics | MetalBridge ARM64, Speed, 896 × 504 internal, 1664 × 936 output |
| Sampling | 348 readings from the engine at roughly five-second intervals |
| Frame generation | Off |

## Documentation

The launcher guide covers setup, controls, presets, local saves and building from source. Apple components are imported locally from the selected DMG. [Launcher guide](docs/macos-launcher.md) · [Engine credits and corresponding source](launcher/vendor/victory/README.md)

[GPL-3.0 license](LICENSE) · [Contributing](CONTRIBUTING.md)
