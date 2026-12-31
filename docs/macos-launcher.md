# 3r1 MetalBridge launcher

3r1 MetalBridge is a native macOS launcher with an included VIctory engine for Apple Silicon. It requires macOS 27 or later.

## Quick start

1. Download the release ZIP, extract it and open **3r1 MetalBridge.app**.
2. Select **Apple Game Porting Toolkit** to visit Apple’s site. Obtain the Game Porting Toolkit 4.0 beta 4 or later DMG.
3. Choose **Install included engine** and select that DMG. 3r1 MetalBridge verifies and unpacks the included VIctory engine, imports the Apple components from the selected disk image, initializes Wine and checks the Metal bridge.
4. Choose the executable from your authorized game installation, then choose the preset, controls and console. Click **Check**, then **Play**.

The release bundles the standalone VIctory 0.6.0 ARM64 engine from Animacustoms. Setup runs directly in 3r1 MetalBridge. **Choose VIctory engine** also supports an existing prepared ARM64 engine, including a previous installation. **Controller** uses ARM64EC. **Mouse and keyboard** uses x86-64 with direct input. Both use native Metal.

[Engine credits and corresponding source](../launcher/vendor/victory/README.md) · [Apple Game Porting Toolkit](https://developer.apple.com/games/game-porting-toolkit/)


## Interface language

3r1 MetalBridge starts with the first supported language in macOS’s preferred language list. The launcher includes English, Italian, Spanish, French, German and Brazilian Portuguese. English is the fallback. In the **Launch** section, use the **Language** menu to change the interface immediately or return to **System language**. 3r1 MetalBridge remembers this selection on your Mac.

The menu changes the launcher’s interface and its own messages. The game and VIctory logs keep their original language, and system dialogs follow macOS. To contribute a translation, add a `Resources/<language>.lproj/Localizable.strings` catalog under `launcher/` based on the English file, then run `bash launcher/test-localization.sh`.


## Graphics presets

### ViceMac

Select your prepared ViceMac checkout in the engine picker to use **M1 Max Quality**. The launcher
uses the included `launcher/m1-max-quality.txt` profile and starts the Rosetta engine through
ViceMac’s own launch script. The profile uses 1280 × 720 SDR, MetalFX temporal, 3× frame generation,
8× anisotropic filtering and a 1272 × 686 Metal drawable. The existing Wine prefix and saves stay
with the selected engine. **Check** verifies the local engine files and shows the render and output
sizes. **Open logs** opens the MetalBridge folder containing the ViceMac log.

### VIctory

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

Enable **Prepare shaders before playing** to have the local engine translate shaders into its cache before starting. The progress bar fills as VIctory reports how many containers it has processed in the latest file. While waiting for the first count, the bar animates. The footer shows elapsed time and how recently the shader log changed. It highlights the wait after one minute without an update. **Skip shaders** asks the engine to finish the current preparation phase and start using the cache it has built so far. The game translates remaining shaders during play. Metal pipeline compilation can still happen on first use. Automatic thread selection follows the engine's settings. Set a limit from one to eight threads in **Advanced settings**.

Use **Open logs** for engine logs and the shader preparation report. **Check** previews the selected launch configuration without starting the title or preparing shaders.

## Local state

The included engine and its Wine prefix are set up in the launcher's Application Support folder. An externally selected engine is copied into its own session folder on first use. Allow disk space for the engine, Wine and shader cache. Each engine installation retains its own prefix and cache. **Data and saves** opens the state folder. The launcher retains its existing configuration and state paths. Saves from other launchers stay in their original prefixes.

## Build, CLI and verification

With Xcode Command Line Tools installed, run `bash launcher/build.sh` to build the app for an existing engine. To build the bundled release, pass the verified [upstream engine archive](https://github.com/Animacustoms/ZverDVD/releases/download/zverdvd-v0.6.0/ZverDVD-engine-0.6.0-arm64.tar.xz) as the second argument.

```bash
bash launcher/build.sh launcher/build /path/to/ZverDVD-engine-0.6.0-arm64.tar.xz
```

The build produces `3r1 MetalBridge.app`.

```bash
bash launcher/metalbridge.sh check "/path/to/engine" "/path/to/game.exe" mouse \
  --preset balanced --prewarm 1 --jobs 4

bash launcher/test-profiles.sh
```

The four-argument CLI still selects Speed and Series S. Use `controller` for ARM64EC or `mouse` for x86-64. The profile tests use synthetic configuration files and no game data. A successful preflight establishes that the launch configuration resolves. Performance and shader preparation time still depend on testing with an authorized installation.
