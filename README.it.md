# 3r1 MetalBridge

Launcher nativo per macOS per un motore VIctory già preparato in locale. Richiede un Mac Apple Silicon con macOS 27 o successivo.

**[Scarica MetalBridge 0.3.0 per Apple Silicon](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.3.0/3r1-MetalBridge-0.3.0-macOS-arm64.zip)** · [Note della release](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.3.0) · [English](README.md)

## Primo avvio

1. Scarica lo ZIP, estrailo e apri **3r1 MetalBridge.app**.
2. Seleziona la cartella del tuo motore VIctory ARM64 e l’eseguibile della tua installazione autorizzata del gioco.
3. Scegli comandi e console. Premi **Verifica**, poi **Gioca**.

**Speed** è il preset predefinito. Puoi scegliere anche Bilanciato, Consigliato, Qualità e Personalizzato. Il launcher può preparare gli shader prima di giocare, mostrare l’avanzamento e saltare quel passaggio su richiesta. Il menu **Lingua** segue macOS e offre italiano, inglese, spagnolo, francese, tedesco e portoghese brasiliano.

Lo ZIP contiene il launcher. Il motore VIctory e i file del gioco provengono dalla tua installazione locale. La [guida del launcher](docs/macos-launcher.md) descrive i requisiti del motore, la preparazione degli shader, i log, i salvataggi e le traduzioni.

## Compilazione e test

Servono gli strumenti da riga di comando di Xcode su Apple Silicon.

```bash
bash launcher/build.sh
bash launcher/test-profiles.sh
bash launcher/test-localization.sh
```

La compilazione produce `launcher/build/3r1 MetalBridge.app`. [Licenza GPL-3.0](LICENSE) · [Contribuire](CONTRIBUTING.md)
