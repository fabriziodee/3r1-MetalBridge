# 3r1 MetalBridge - Validazione tecnica

[English](TESTING.md) | [Tutorial](TUTORIAL.it.md)

## RC1 ricompilata: risultati storici

| Gruppo | Superati |
| --- | ---: |
| Formati e unpacking | 139 |
| Test HLE selezionati | 385 |
| DirectStorage helper integrato | 1 |
| Totale | 525 |

Copertura HLE: input, audio, FidelityFX, salvataggi, memoria, operazioni asincrone, lifecycle, DirectStorage e scheduling. Risultati locali selezionati, non intera suite o validazione indipendente della Build 15.

## Build 15
Installazione locale, avvio bridge Metal e integrita SHA-256 verificati. Gameplay prolungato e riproduzione indipendente ancora da completare.

## Riproduzione
Dalla radice del repository:

```sh
bash launcher/test-profiles.sh
bash launcher/test-localization.sh
```

Vedi [test sintetici Native](engine/README.md). Questi comandi non riproducono tutti i 525 test storici. Scarica gli archivi e SHA256SUMS.txt nella stessa cartella ed esegui `shasum -a 256 -c SHA256SUMS.txt`.

## Prestazioni
Misure storiche M1 Max 32 GB Eco Speed, FG off, 960x540 interni / 1920x1080 uscita: media 27,58 FPS, finestra peggiore 24,93 FPS (non 1% low), 8.303 frame. Obiettivo: 30 FPS sostenuti.

Rush Hour: 150 secondi, 1280x720 interni / 1920x1080 uscita, MetalFX Temporal, SDR, FG off. Vedi [metodologia](BENCHMARKS.md). Separa FPS renderizzati e generati; non pubblicare dati di gioco o percorsi personali.
