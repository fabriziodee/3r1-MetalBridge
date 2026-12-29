# 3r1 MetalBridge

Launcher nativo per macOS con VIctory incluso. Richiede un Mac Apple Silicon con macOS 27 o successivo.

**[Scarica 3r1 MetalBridge 0.4.0 per Apple Silicon](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.4.0/3r1-MetalBridge-0.4.0-macOS-arm64.zip)** · [Note della release](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.4.0) · [English](README.md)

## Primo avvio

1. Estrai lo ZIP e apri **3r1 MetalBridge.app**.
2. Scarica il DMG del [Game Porting Toolkit di Apple](https://developer.apple.com/games/game-porting-toolkit/) 4.0 beta 4 o successivo. Premi **Installa il motore incluso** e seleziona il DMG.
3. Scegli l’eseguibile della tua installazione autorizzata del gioco. Premi **Verifica**, poi **Gioca**.

**Speed** è il preset grafico predefinito. Il launcher può preparare gli shader prima di giocare e segue la lingua di macOS. La [guida del launcher](docs/macos-launcher.md) descrive i comandi, i salvataggi, il selettore della lingua e le impostazioni grafiche avanzate.

La release include il motore VIctory 0.6.0 di Animacustoms. 3r1 MetalBridge importa i componenti Apple dal DMG che selezioni. Consulta i [crediti e i sorgenti corrispondenti del motore](launcher/vendor/victory/README.md).

## Compilazione e test

Servono gli strumenti da riga di comando di Xcode su Apple Silicon.

```bash
bash launcher/build.sh
bash launcher/test-profiles.sh
bash launcher/test-localization.sh
```

Le [istruzioni di compilazione](docs/macos-launcher.md#build-cli-and-verification) spiegano come includere l’archivio verificato del motore. [Licenza GPL-3.0](LICENSE) · [Contribuire](CONTRIBUTING.md)
