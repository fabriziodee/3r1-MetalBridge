# 3r1 MetalBridge Launcher

A native macOS launcher for starting a locally installed VIctory engine with the ZverDVD graphics presets on Apple Silicon.

## Quick start

1. Install the Xcode Command Line Tools if needed with `xcode-select --install`.
2. From the repository root, run `bash launcher/build.sh`.
3. Open `launcher/build/3r1 MetalBridge.app`. Choose your prepared VIctory engine and the executable of a title you are authorized to run.
4. Choose the preset, controls and console. Select **Check** to check the engine and arguments, then **Play** to start.

The app requires an Apple Silicon Mac with macOS 27 or later and a prepared engine containing its `target/engine/engine.json` manifest, ARM64 Wine and the runtime for the selected input. **Controller** uses ARM64EC. **Mouse and keyboard** uses x86-64 with direct input. Both use native Metal. The reference engine for preflight is VIctory 0.6.0, commit `ff89b363769acb470ea652d3d30c1cc8a2444788`.

## Interface language

MetalBridge starts with the first supported language in macOS’s preferred language list. The launcher includes English, Italian, Spanish, French, German and Brazilian Portuguese. English is the fallback. In the **Launch** section, use the **Language** menu to change the interface immediately or return to **System language**. MetalBridge remembers this selection on your Mac.

The menu changes the launcher’s interface and its own messages. The game and VIctory logs keep their original language, and system dialogs follow macOS. To contribute a translation, add a `Resources/<language>.lproj/Localizable.strings` catalog under `launcher/` based on the English file, then run `bash launcher/test-localization.sh`.


## Graphics presets

The launcher reads the local engine's profile lists. These are the reference sizes for VIctory 0.6.0.

| Preset | Internal rendering | Output |
| --- | --- | --- |
| Speed (default) | 896 × 504 | 1664 × 936 |
| Balanced | 1024 × 576 | 1664 × 936 |
| Recommended | 1152 × 648 from above 24 GiB, 1024 × 576 up to 24 GiB | 1664 × 936 |
| Quality | 1280 × 720 by default | 1920 × 1080 |
| Custom | 50% to 100% of the selected output | 720p, 936p, 1080p, 1440p or 2160p |

**Advanced settings** includes Stable, which follows the selected preset's standard switches, and Diagnostics, which logs CPU, GPU and queue timing. Frame generation and DualSense follow the selected preset in Auto. HDR requires matching support in the local engine and display. The manual Custom preset exposes output and internal scaling.

## Shader preparation

Enable **Prepare shaders before playing** to have the local engine translate shaders into its cache before starting. The launcher shows progress as the engine reports it. **Skip shaders** asks the engine to finish the current preparation phase and start using the cache it has built so far. The game translates remaining shaders during play. Metal pipeline compilation can still happen on first use. Automatic thread selection follows the engine's settings. Set a limit from one to eight threads in **Advanced settings**.

Use **Open logs** for engine logs and the shader preparation report. **Check** previews the selected launch configuration without starting the title or preparing shaders.

## Local state

On the first launch, MetalBridge copies the local engine into its own Application Support folder and initializes a Wine prefix. Allow disk space for the engine, Wine and shader cache. MetalBridge reuses its own prefix and cache across runs with the same engine installation. Existing ZverDVD saves are stored in that launcher's prefix. **Data and saves** opens the MetalBridge state folder.

## CLI and verification

```bash
bash launcher/metalbridge.sh check "/path/to/engine" "/path/to/game.exe" mouse \
  --preset balanced --prewarm 1 --jobs 4

bash launcher/test-profiles.sh
```

The four-argument CLI still selects Speed and Series S. Use `controller` for ARM64EC or `mouse` for x86-64. The profile tests use synthetic configuration files and no game data. A successful preflight establishes that the launch configuration resolves. Performance and shader preparation time still depend on testing with an authorized installation.
