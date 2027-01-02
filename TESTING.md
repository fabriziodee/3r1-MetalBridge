# 3r1 MetalBridge - Technical validation

[Italiano](TESTING.it.md) | [Tutorial](TUTORIAL.md)

## Historical rebuilt RC1

| Group | Passed |
| --- | ---: |
| Formats and unpacking | 139 |
| Selected HLE tests | 385 |
| Integrated DirectStorage helper | 1 |
| Total | 525 |

HLE coverage: input, audio, FidelityFX, saves, memory, asynchronous operations, lifecycle, DirectStorage and scheduling. Developer-reported selected tests, not the full suite or independent Build 15 validation.

## Build 15
Local installation, Metal bridge startup and package SHA-256 checks passed. Extended gameplay and independent reproduction remain pending.

## Reproduction
From repository root:

```sh
bash launcher/test-profiles.sh
bash launcher/test-localization.sh
```

See [native synthetic tests](engine/README.md). These commands do not reproduce all 525 historical tests. Download the release archives and SHA256SUMS.txt into one directory and run `shasum -a 256 -c SHA256SUMS.txt`.

## Performance
Historical M1 Max 32 GB Eco Speed, FG off, 960x540 internal / 1920x1080 output: mean 27.58 FPS, lowest sampled window 24.93 FPS (not 1% low), 8,303 frames. Target: sustained 30 FPS.

Rush Hour: 150 seconds, 1280x720 internal / 1920x1080 output, MetalFX Temporal, SDR, FG off. See [methodology](BENCHMARKS.md). Separate rendered and generated FPS; do not publish game data or personal paths.
