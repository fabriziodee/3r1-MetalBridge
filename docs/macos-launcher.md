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

### MetalBridge Native
Select your prepared ViceMac checkout in the engine picker. MetalBridge starts the existing Rosetta
engine, Metal bridge and Wine prefix through ViceMac’s launch script.

| Preset | Output | Render scale | Frame generation |
| --- | --- | --- | --- |
| M1 Max Quality | 1280 × 720 | 50% | 3× |
| M1 Max Performance | 1280 × 720 | 45% | 3× |
| M1 Max Detail | 1664 × 936 | 44% | 3× |
| ViceMac Standard | 1920 × 1080 | 50% | 2× |
| M1 Max Native FPS | 1280 × 720 | 45% | Off |

The 720p profiles use a 1272 × 686 Metal drawable and default to SDR.
Quality, Performance, Detail and Standard use 8× anisotropy. Performance and Native FPS reduce
distant detail, crowd and traffic. Native FPS disables the anisotropy override and sets a 60 FPS
cap for measuring real frames. Standard uses
60% crowd and traffic, 50% draw distance, and FSR 4 Lite-RG when the 1080p bridge and runtime
are installed. MetalFX temporal is the fallback. The other presets default to MetalFX temporal.

**Advanced settings** lets you change resolution through 4K, render scale, the upscaler, 2× or 3×
frame generation, HDR, anisotropy, crowd, traffic, draw distance, mip levels, controls, shader
preparation and diagnostics. 1440p and 4K select Series X. The custom 1800p mode
uses 3200 × 1800 with Series S. ViceMac keeps separate overrides for
each preset. The default one-level mip drop uses ViceMac's BC3 protection for textures
up to 1024 pixels on the longest side.

**M1 Max Native FPS** uses the Metal ambient estimate to restore indirect light in
shadowed areas. It enables the temporal colour clamp and waits for pipelines for
draws that initialize material textures once. The smaller tile sizes in this
preset apply on M1 Max at 720p and 1800p with 45% render scale.

**Automatic Apple Silicon** chooses the Base, Pro, Max or Ultra profile using the Mac's chip and memory.
Each profile is also selectable directly. All four start at 1080p SDR with frame generation off.
Base uses the 16 GB memory set. Pro and Max render at 58 percent. Ultra renders at 66 percent.
The Max preset can use the measured 1080p tile table on M1 Max.

Open **Preset Library** to give the current settings a name and keep a copy
independently of the built-in profile. Select a saved profile and click **Apply**
with the matching engine selected. **Export JSON** produces a portable profile
with graphics, input options and supported tuning parameters. Paths to the
engine, game and local controls are excluded. Imported JSON adds a profile to
the list, and you can review it before applying it.
[Community presets](../presets/community/)

In **Advanced settings → Peripherals**, choose how the engine uses paired controllers, keyboard,
mouse look, native DualSense, Wine vibration, and the Mac's current audio output. These choices
are shared across graphics presets. Use **Wine controller slot** to make one of the four Wine
controllers the primary gamepad when using the rebuilt engine. **Controls INI** selects a bindings file. The engine can write
changes made through its controls menu to the selected file. Per-device pairing and the default audio
device are managed in macOS.

**Check** verifies the local engine files and reports the resolved render size, output, upscaler
and frame-generation factor. During play the launcher reads ViceMac's timestamps to show
rendered and displayed FPS separately, the observed frame-generation factor and the 95th
percentile of rendered frame time. At 60 rendered FPS, one frame has about 16.7 ms.
**Open logs** opens MetalBridge's session logs. **Open ViceMac** opens
the checkout's own app for setup, controller bindings and other engine settings when it is present.

### Rush Hour

Choose **150 s** for the built-in Rush Hour standard route. It covers travel on foot,
city traffic and a highway escape. At **1080p**, MetalBridge uses 1280 × 720 internal
rendering. Choose **60 s** for the signed Rush Hour Short scene installed in
`~/Library/Application Support/WinMac/Scenes`.

Both options use SDR, MetalFX Temporal, zero generated frames and a 60 FPS cap.
The launcher uses the M1 Max Native FPS preset and its advanced overrides. The
runner applies display settings to a private copy of the saves and keeps the result
under `~/Library/Application Support/3r1 MetalBridge/Benchmarks`.

The standard route requires the patched engine in [the native engine build](../engine/README.md).
The runner reports missed actions and route deviations. Comparable runs can include
`evidence.json` with native frame timing and general hardware details when the log
confirms the rendered dimensions, SDR and zero generated frames.

### All engine parameters

The editor reads the switch catalogue from the chosen WinMac or ViceMac checkout, including choices,
defaults and hardware notes supplied by that revision. For VIctory it discovers settings named in
the installed launch scripts and profiles. You can also enter a supported parameter by name.
An override takes priority over preset and basic settings. Expand **Settings passed to the engine**
to see the resolved launch values. The session log records the settings the engine actually uses.

The command-line driver accepts a local `--switches-file` with one `NAME=value` assignment per line.
`inspect` shows the resolved launch values without starting the game. With ViceMac, an explicit
render size or scale selects the corresponding sizing path when the render mode has no explicit
override of its own.

### Upstream review, 2026-12-31

ViceMac added its detailed F9 HUD, F10 shadow controls and a native launcher. Its frame-generation
changes address presentation and stability. The local catalogue follows the options shipped with
the selected engine revision. [ViceMac HUD and launch controls](https://github.com/Dhwaj1108/ViceMac/commit/f46a775a68020db95c5f118d24cfdb6c7fc3961a)

WinMac improved small-grid frame generation and grouped several processor optimizations. The
processor switches are already in the local ViceMac launcher. Upstream measured that set on Apple
family 10. [Small-grid frame generation](https://github.com/sahib453/WinMac/commit/0595929e75d69689f4baafc5491d4484f4453dbf) · [CPU and GPU defaults](https://github.com/sahib453/WinMac/commit/cb1d16833700304fb9a03c4a348c5788feebea2b)

HybridMac reported lower MetalFX processing time on M2 and corrected a power-line rendering path
that stopped M1 Max and M2 Max sessions. Silica corrected flickering shadow tiles. These are
engine-specific candidates for a controlled comparison. [HybridMac M2 timings](https://github.com/TheHandsomeShr3k/HybridMac/commit/d4567302fe4ed54f6567b860f7ce4ab997e5745f) · [HybridMac M1/M2 fix](https://github.com/TheHandsomeShr3k/HybridMac/commit/4555fcfef3992124e843dbd5698830d70936bbbb) · [Silica shadow fix](https://github.com/Silica01/Silica/commit/51d33202e850ec0da2856b9562b6a4a5ed4bedcc)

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
