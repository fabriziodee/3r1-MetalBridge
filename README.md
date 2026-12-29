# 3r1 MetalBridge

Native macOS launcher with VIctory included. Requires an Apple Silicon Mac with macOS 27 or later.

**[Download 3r1 MetalBridge 0.4.0 for Apple Silicon](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.4.0/3r1-MetalBridge-0.4.0-macOS-arm64.zip)** · [Release notes](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.4.0) · [Italiano](README.it.md)

## Get started

1. Extract the ZIP and open **3r1 MetalBridge.app**.
2. Get the [Apple Game Porting Toolkit](https://developer.apple.com/games/game-porting-toolkit/) 4.0 beta 4 or later DMG. Click **Install included engine** and select that file.
3. Choose the executable from your authorized game installation. Click **Check**, then **Play**.

**Speed** is the default graphics preset. The launcher can prepare shaders before play and follows the language of macOS. The [launcher guide](docs/macos-launcher.md) covers controls, saves, the language selector and advanced graphics settings.

The release includes the standalone VIctory 0.6.0 engine from Animacustoms. 3r1 MetalBridge obtains Apple’s components from the DMG you select. See the [credits and corresponding engine source](launcher/vendor/victory/README.md).

## Build and test

Use the Xcode Command Line Tools on Apple Silicon.

```bash
bash launcher/build.sh
bash launcher/test-profiles.sh
bash launcher/test-localization.sh
```

See the [build instructions](docs/macos-launcher.md#build-cli-and-verification) for embedding the verified upstream archive. [GPL-3.0 license](LICENSE) · [Contributing](CONTRIBUTING.md)
