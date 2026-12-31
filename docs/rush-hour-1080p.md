# Rush Hour at 1080p

Local runs on a 32-core M1 Max with 32 GB of unified memory. Each uses the signed 60-second `rush-short` v1 route, Series S, SDR, MetalFX Temporal, a 1272 × 686 drawable, F10 object distance at 100%, and frame generation and ray tracing off. The internal resolution was 1120 × 624 and output was 1920 × 1080 in each run.

| Bridge configuration | Rendered FPS | Mean GPU time | GPU errors |
| --- | ---: | ---: | ---: |
| Reference | 18.72 | 54.8 ms | 0 |
| 1080p tile table | 18.92 | 53.1 ms | 0 |
| Tile table with lane branches and grouped depth copies | 18.98 | 53.8 ms | 0 |

The 1080p table selects 16 × 16 or 32 × 16 tiles for eight pass classes on M1 Max. In the profiling run the main geometry class took about 6.7% less time with 16 × 16 tiles. The synthetic Metal test checks that all three tile sizes produce identical colour output. The release keeps the tile table and leaves the additional trial switches opt-in. The overall FPS difference was small in this comparison. The Base, Pro, and Ultra profiles are starting points for other chips.

## Geometry and shadow follow-up

The local engine update adds 32 × 16 tiles for one 1536 × 6144 depth-atlas pass class. It also keeps the indirect compute clamp and dispatch in one Metal 4 encoder, with a device-visible barrier and the existing work limits. The benchmark repeats the same scene and picture settings listed above on the M1 Max.

| Bridge configuration | Rendered FPS | Mean GPU time | Median window p95 | GPU errors |
| --- | ---: | ---: | ---: | ---: |
| Installed 0.5.0 reference | 19.08 | 53.82 ms | 60.90 ms | 0 |
| Inline barrier trial | 19.32 | 52.68 ms | 59.05 ms | 0 |
| Final bridge with automatic selection | 19.47 | 52.69 ms | 58.70 ms | 0 |

On this Mac the synthetic tests compared colour and depth across all three tile sizes and verified GPU-written indirect arguments with both encoder paths. The final drive completed without route disturbances or hitches over 100 ms.

## Projects reviewed

- ViceMac's current launcher update adds game discovery and helper installation. MetalBridge uses the local executable picker and a build based on the prepared checkout. [ViceMac changes](https://github.com/Dhwaj1108/ViceMac/commit/f5360933e1085d56d644eab1792d6f7221020c7d)
- WinMac 0.1.22 includes targeted alias barriers and benchmark privacy improvements. The launcher leaves the existing family-specific alias settings in place and the benchmark exports a separate summary for sharing. [WinMac release](https://github.com/sahib453/WinMac/releases/tag/v0.1.22)
- HybridMac's faster world-hint search is used by generated frames. Its limit on parallel acceleration-structure builds addresses hangs with ray tracing. Hayt's async RT lane also targets ray-tracing work. [HybridMac changes](https://github.com/TheHandsomeShr3k/HybridMac/commit/ec915d9cb2a86d9c32dce9c9cb369603c292b567), [Hayt changes](https://github.com/dartersfloss/hayt/pull/160)
- MetalWatch VI records independent M1 Max results for ZverDVD and separate 1080p results on newer GPUs for Florida Driving Sim. These local runs document this release and can be reproduced for independent verification. [M1 guide](https://metalwatch-vi.github.io/m1/), [MetalWatch VI](https://metalwatch-vi.github.io/)
