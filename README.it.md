<div align="center">

# 3r1 MetalBridge

Launcher Metal nativo per Apple Silicon, con VIctory incluso.

**[Scarica la 0.5.0 in anteprima per macOS](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.5.0/3r1-MetalBridge-0.5.0-macOS-arm64.zip)** · [Note della release](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.5.0) · [English](README.md)

macOS 27 o successivo · VIctory 0.6.0 · Interfaccia in sei lingue

![3r1 MetalBridge con il preset Speed e la barra di avanzamento degli shader](docs/images/shader-preparation.jpg)

<sub>Anteprima del launcher con percorsi e conteggi dimostrativi.</sub>

</div>

## Primo avvio

1. Estrai lo ZIP e apri **3r1 MetalBridge.app** su un Mac Apple Silicon.
2. Scarica il DMG del [Game Porting Toolkit di Apple](https://developer.apple.com/games/game-porting-toolkit/) 4.0 beta 4 o successivo. Premi **Installa il motore incluso** e seleziona il DMG.
3. Scegli l’eseguibile dalla tua installazione del gioco. Premi **Verifica** e poi **Gioca**.

**Speed** è il preset predefinito. Scegli Balanced, Recommended, Quality o Custom per regolare prestazioni, risoluzione e scala di rendering. Il launcher segue la lingua di macOS e puoi cambiarla dal menu **Lingua**.

Seleziona una copia di **ViceMac** già configurata per usare i profili automatici Apple Silicon, scegliere le periferiche e misurare gli FPS nativi con Rush Hour. Consulta la [guida al launcher](docs/macos-launcher.md#vicemac) e [le istruzioni per compilare il motore](engine/README.md).

## Preparazione degli shader

Attiva **Prepara gli shader prima di giocare** per compilare la cache prima dell’avvio. La barra mostra quanti contenitori shader VIctory ha elaborato nell’ultimo file riportato e si anima in attesa del primo conteggio. Il launcher mostra anche il tempo trascorso e da quanto manca un aggiornamento del log. Dopo un minuto di silenzio, evidenzia l’attesa.

## Prestazioni con Speed

**27,1 FPS mediani con la generazione dei fotogrammi disattivata** in una precedente sessione locale con il preset Speed e lo stesso motore VIctory 0.6.0.

| Configurazione della prova | Valore |
| --- | --- |
| Mac | MacBook Pro, Apple M1 Max, 32 GB |
| Grafica | Metal nativo, preset Speed, uscita 1664 × 936 |
| Campionamento | 348 misure del motore a intervalli di circa cinque secondi |
| Frame generation | Disattivata |

## Documentazione

La [guida del launcher](docs/macos-launcher.md) descrive installazione, comandi, preset, salvataggi locali e compilazione. Consulta anche i [crediti e i sorgenti corrispondenti di VIctory](launcher/vendor/victory/README.md). I componenti Apple vengono importati in locale dal DMG selezionato.

[Licenza GPL-3.0](LICENSE) · [Contribuire](CONTRIBUTING.md)
