<div align="center">

# 3r1 MetalBridge

Launcher Metal nativo per Apple Silicon, con VIctory incluso.

**[Scarica la 0.6.0 per macOS](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.6.0/3r1-MetalBridge-0.6.0-macOS-arm64.zip)** · [Note della release](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.6.0) · [English](README.md)

macOS 27 o successivo · VIctory 0.6.0 · Interfaccia in sei lingue

![3r1 MetalBridge con il preset Speed e la barra di avanzamento degli shader](docs/images/shader-preparation.jpg)

<sub>Anteprima del launcher con percorsi e conteggi dimostrativi.</sub>

</div>

## Primo avvio

1. Estrai lo ZIP, sposta **3r1 MetalBridge.app** in **Applicazioni** e aprila sul tuo Mac Apple Silicon.
2. Scarica il DMG del [Game Porting Toolkit di Apple](https://developer.apple.com/games/game-porting-toolkit/) 4.0 beta 4 o successivo. Premi **Installa il motore incluso** e seleziona il DMG.
3. Scegli l’eseguibile dalla tua installazione del gioco. Premi **Verifica** e poi **Gioca**.

**Speed** è il preset predefinito. Scegli Balanced, Recommended, Quality o Custom per regolare prestazioni, risoluzione e scala di rendering. Il launcher segue la lingua di macOS e puoi cambiarla dal menu **Lingua**.

Per usare **MetalBridge nativo**, configura la versione compatibile di ViceMac, segui la guida di compilazione e seleziona la cartella del motore nel launcher. Scegli l’eseguibile dalla tua installazione e premi **Verifica** per controllare motore, risoluzione, upscaler e frame generation. [Guida al launcher](docs/macos-launcher.md#vicemac) · [Compilazione del motore](engine/README.md)

## Preset e parametri

Il motore nativo offre i profili Apple Silicon **Base**, **Pro**, **Max** e **Ultra**, anche con selezione automatica. Da **Impostazioni** puoi regolare grafica, comandi e periferiche. **Tutti i parametri del motore** permette di cercare e modificare le opzioni avanzate. La **Libreria preset** salva copie con un nome e permette di importare o esportare file JSON. [Preset della community](presets/community/)

## Condividi un risultato

1. Seleziona il motore nativo ricompilato e avvia **Rush Hour standard** da **150 s** a **1080p**. Verifica 1280 × 720 interni, MetalFX Temporal, SDR e frame generation disattivata.
2. Apri la cartella del rapporto dal launcher. Per le prove confrontabili trovi `evidence.json` con le misure.
3. Invia chip, memoria, macOS, versione del motore, impostazioni e risultati dal modulo GitHub. Il modulo accetta anche altri benchmark con percorso, durata e passaggi per ripeterli. Puoi allegare il preset esportato. [Invia un benchmark](https://github.com/fabriziodee/3r1-MetalBridge/issues/new?template=benchmark.yml)

MetalBridge 0.6.0 ha registrato **16,48 FPS nativi** in una prova
confrontabile su M1 Max con il raggruppamento sperimentale dei draw attivo.
[Misure e condizioni di prova](docs/rush-hour-1080p.md)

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
