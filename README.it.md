<div align="center">

# 3r1 MetalBridge

Launcher e motori MetalBridge per Apple Silicon.

**[Scarica la 0.7.0 Build 15 per macOS](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.7.0/3r1-MetalBridge-0.7.0-macOS-arm64.zip)** · [Note della release](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.7.0) · [English](README.md)

macOS 27 o successivo · Interfaccia in sei lingue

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

**[Tutorial di installazione](TUTORIAL.it.md) | [Test tecnici](TESTING.it.md)**

## 0.7.0 — Panoramica della release

**3r1 MetalBridge 0.7.0, Build 15** è disponibile su GitHub Releases. La validazione indipendente è ancora in corso.

- Risoluzione interna e di presentazione indipendenti.
- 3r1 MetalBridge MultiFrame sperimentale: 2x, 3x e 4x.
- Gestione persistente dei salvataggi.
- Profilo prestazionale per mouse e tastiera con 17 impostazioni di ottimizzazione integrate.
- Integrazione benchmark ARM64 e report.
- Interfaccia aggiornata in sei lingue.

### Risultati prestazionali locali

| Parametro | Risultato |
| --- | --- |
| Hardware | Apple M1 Max, 32 GB |
| Preset | Eco Speed |
| Risoluzione interna | 960 x 540 |
| Risoluzione di uscita | 1920 x 1080 |
| Frame generation | Disattivata |
| Media FPS storica | 27,58 |
| Finestra campionata peggiore | 24,93 FPS |
| Frame campionati | 8.303 |
| Obiettivo | 30 FPS sostenuti |

Misure storiche dello sviluppo locale, non ancora
riprodotte indipendentemente sulla release definitiva.
I risultati Rush Hour sono misurati separatamente.

La release include launcher e motore ARM64, archivio dei sorgenti corrispondenti e checksum SHA-256. Gli archivi non sono stati sottoposti a verifica indipendente.

[Motore ARM64](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.7.0/3r1-MetalBridge-Engine-0.7.0-arm64.tar.xz) · [Sorgenti corrispondenti](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.7.0/3r1-MetalBridge-Engine-0.7.0-sources.tar.xz) · [SHA-256](https://github.com/fabriziodee/3r1-MetalBridge/releases/download/v0.7.0/SHA256SUMS.txt)

L’installazione locale della Build 15 e il controllo di avvio del bridge Metal sono riusciti. Restano da approfondire gli avvisi Wine WoW64 rundll32 c0000135 e l’assenza di dxc-d3dmetal. La validazione prolungata del gameplay finale è ancora da effettuare.

[Progressi](PROGRESS.md) | [Roadmap](ROADMAP.md)

## Valutazione indipendente

MetalBridge accoglie valutazioni riproducibili della community Apple Silicon. Rendering nativo e presentazione interpolata sono riportati separatamente. Il checkpoint Eco Speed non è direttamente confrontabile con Rush Hour.

525 test tecnici selezionati superati sul precedente candidato RC1 ricompilato: validazione riportata dagli sviluppatori, non una prova indipendente di gameplay prolungato.

[Metodologia benchmark](BENCHMARKS.md) · [Compatibilità hardware](COMPATIBILITY.md) · [Cronologia release](CHANGELOG.md)

## Primo avvio

1. Estrai lo ZIP, sposta **3r1 MetalBridge.app** in **Applicazioni** e aprila sul tuo Mac Apple Silicon.
2. Scarica il DMG del Game Porting Toolkit 4.0 beta 4 o successivo. Premi **Installa MetalBridge ARM64** e seleziona il DMG. [Game Porting Toolkit di Apple](https://developer.apple.com/games/game-porting-toolkit/)
3. Scegli l’eseguibile dalla tua installazione del gioco. Premi **Verifica** e poi **Gioca**.

**Speed** è il preset predefinito su MetalBridge ARM64. Scegli Balanced, Recommended, Quality o Custom per regolare prestazioni, risoluzione e scala di rendering. Il launcher segue la lingua di macOS e puoi cambiarla dal menu **Lingua**.

Per usare **MetalBridge Native**, segui la guida di compilazione e seleziona la cartella del motore appena preparata. Premi **Verifica** per controllare risoluzione, upscaler e frame generation. Quando entrambi i motori sono pronti, passa dall’uno all’altro nel launcher con **Usa MetalBridge ARM64** e **Usa MetalBridge Native**. [Guida al launcher](docs/macos-launcher.md#metalbridge-native) · [Compilazione del motore](engine/README.md)

## Preset e parametri

Il motore nativo offre i profili Apple Silicon **Base**, **Pro**, **Max** e **Ultra**, anche con selezione automatica. Da **Impostazioni** puoi regolare grafica, comandi e periferiche. **Tutti i parametri del motore** permette di cercare e modificare le opzioni avanzate. La **Libreria preset** salva copie con un nome e permette di importare o esportare file JSON. [Preset della community](presets/community/)

## Condividi un risultato

1. Seleziona il motore nativo ricompilato e avvia **Rush Hour standard** da **150 s** a **1080p**. Verifica 1280 × 720 interni, MetalFX Temporal, SDR e frame generation disattivata.
2. Apri la cartella del rapporto dal launcher. Per le prove confrontabili trovi `evidence.json` con le misure.
3. Invia chip, memoria, macOS, versione del motore, impostazioni e risultati dal modulo GitHub. Il modulo accetta anche altri benchmark con percorso, durata e passaggi per ripeterli. Puoi allegare il preset esportato. [Invia un benchmark](https://github.com/fabriziodee/3r1-MetalBridge/issues/new?template=benchmark.yml)

MetalBridge 0.6.1 ha registrato **16,25 FPS nativi** in una prova
confrontabile su M1 Max con il raggruppamento dei draw diretti e indiretti attivo.
[Misure e condizioni di prova](docs/rush-hour-1080p.md)

## Preparazione degli shader

Attiva **Prepara gli shader prima di giocare** per compilare la cache prima dell’avvio. La barra mostra quanti contenitori shader ha elaborato il motore nell’ultimo file riportato e si anima in attesa del primo conteggio. Il launcher mostra anche il tempo trascorso e da quanto manca un aggiornamento del log. Dopo un minuto di silenzio, evidenzia l’attesa.

## Prestazioni con Speed

**27,1 FPS nativi mediani** in una precedente sessione locale con il preset Speed e il runtime incluso in MetalBridge ARM64.

| Configurazione della prova | Valore |
| --- | --- |
| Mac | MacBook Pro, Apple M1 Max, 32 GB |
| Grafica | MetalBridge ARM64, Speed, 896 × 504 interni, uscita 1664 × 936 |
| Campionamento | 348 misure del motore a intervalli di circa cinque secondi |
| Frame generation | Disattivata |

## Documentazione

La guida del launcher descrive installazione, comandi, preset, salvataggi locali e compilazione. I componenti Apple vengono importati in locale dal DMG selezionato. [Guida al launcher](docs/macos-launcher.md) · [Crediti e sorgenti del motore](launcher/vendor/victory/README.md)

[Licenza GPL-3.0](LICENSE) · [Contribuire](CONTRIBUTING.md)
