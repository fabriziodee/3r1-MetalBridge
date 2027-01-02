# Performance evidence

## Historical local measurements

| Workload | Hardware | Internal / output | FG | Result |
|---|---|---|---|---|
| Eco Speed | M1 Max, 32 GB | 960×540 / 1920×1080 | Off | 27.58 FPS mean; lowest sampled window 24.93 FPS; 8,303 sampled frames |
| ARM64 Speed | M1 Max, 32 GB | 896×504 / 1664×936 | Off | 27.1 FPS median across 348 readings |
| Rush Hour 0.6.1 | M1 Max | See protocol | Off | 16.25 native FPS |

Source: historical repository README and [Rush Hour evidence](docs/rush-hour-1080p.md). These are developer-reported historical results, not independent final 0.7.0 measurements. Lowest sampled window is not 1% low. Do not combine workloads or infer sustained performance from peaks.

## Reproduction

Use the [Rush Hour protocol](docs/rush-hour-1080p.md): standard route, 150 seconds, 720p internal, 1080p output, MetalFX Temporal, SDR, FG off. Record release, commit, engine, chip, GPU cores, RAM, OS, preset, cache state, route, duration, mean/median FPS, 1% low, frame-time percentiles, stalls, memory, swap, crashes and GPU errors. Report missing metrics as unavailable. Repeat runs and disclose deviations. Keep generated frames separate.

Submit sanitized evidence via the [benchmark form](https://github.com/fabriziodee/3r1-MetalBridge/issues/new?template=benchmark.yml). Do not upload game data, shaders, personal paths or proprietary assets. Independent reproduction, visual fidelity and extended endurance remain to be documented.
