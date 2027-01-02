# 3r1 MetalBridge 0.7.0 - Tutorial Build 15

[English](TUTORIAL.md) | [Test](TESTING.it.md)

## Installazione
1. Mac Apple Silicon, macOS 27 o successivo.
2. Scarica la [release completa](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.7.0), verifica SHA-256, estrai lo ZIP e sposta l'app in Applicazioni.
3. Scarica Apple Game Porting Toolkit 4.0 beta 4 o successivo.
4. Apri il launcher, scegli Installa MetalBridge ARM64 e seleziona il DMG.
5. Seleziona l'eseguibile della tua installazione autorizzata, premi Verifica e Gioca.

## Configurazione
ARM64: parti da Speed. Native: segui la [guida motore](engine/README.md) e seleziona il motore preparato. Usa il profilo automatico Apple Silicon o Custom per risoluzioni interne e di uscita indipendenti. Parti con FG off; prova MultiFrame 2x, 3x, 4x dove supportato con MetalFX Temporal. Separa FPS renderizzati e interpolati.

## Salvataggi e shader
Fai un backup prima di importare salvataggi. Usa la gestione salvataggi del launcher e Dati e salvataggi per individuare lo stato locale. Attiva la preparazione shader e attendi il completamento. Conserva cache e salvataggi durante la diagnostica.

## Diagnostica
Usa Verifica e Apri log. Gli avvisi rundll32 c0000135 e dxc-d3dmetal assente non hanno impedito installazione e avvio del bridge nella verifica locale Build 15; le cause restano da accertare.

[Benchmark](BENCHMARKS.md) | [Compatibilita](COMPATIBILITY.md) | [Guida storica](docs/macos-launcher.md)
