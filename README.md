# 3r1 MetalBridge

A native macOS launcher for a locally prepared VIctory engine. Requires an Apple Silicon Mac with macOS 27 or later.

**[Download MetalBridge 0.3.0 for Apple Silicon](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.3.0/3r1-MetalBridge-0.3.0-macOS-arm64.zip)** · [Release notes](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.3.0) · [Italiano](README.it.md)

## Get started

1. Download the ZIP, extract it and open **3r1 MetalBridge.app**.
2. Select your prepared ARM64 VIctory engine folder and the executable from your authorized game installation.
3. Choose your controls and console. Click **Check**, then **Play**.

**Speed** is the default. Balanced, Recommended, Quality and Custom cover other graphics settings. The launcher can prepare shaders before play, display progress and skip that step on request. The **Language** menu follows macOS by default and offers English, Italian, Spanish, French, German and Brazilian Portuguese.

The ZIP contains the launcher. The VIctory engine and game files come from your local installation. See the [launcher guide](docs/macos-launcher.md) for engine requirements, shader preparation, logs, saves and translations.

## Build and test

Use the Xcode Command Line Tools on Apple Silicon.

```bash
bash launcher/build.sh
bash launcher/test-profiles.sh
bash launcher/test-localization.sh
```

The build produces `launcher/build/3r1 MetalBridge.app`. [GPL-3.0 license](LICENSE) · [Contributing](CONTRIBUTING.md)
