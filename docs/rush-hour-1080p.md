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

## Compute shader follow-up

GPU timestamps on the same route attributed 2.07 ms per frame to the ray-binning compute spans over two dispatches, 1.38 ms to MetalFX Temporal, and 0.59 ms to culling argument initialization. The timestamps measure encoder spans, which can include synchronization. The compiler reported 1,488 bytes of spill for one ray-resolve pipeline measured in a mixed span. Final FPS measurements use the standard uninstrumented path.

The bridge checks indirect compute work with overflow-safe products. Draws divide to cap the instance count only when the requested work exceeds its budget. The Metal test matches the reference output and budget updates for every indirect command type, including zero dimensions, overflow and boundaries around the work limits.

The engine can target individual compute shaders for first-lane broadcast removal. It uses strict uniformity analysis and caches each selected translation separately. In offline translation probes on the profiled shaders, first-lane operations fell from four to zero for ray binning, from 34 to 13 for one ray-resolve variant, and from five to one for the shadow-trace variant.

| Bridge configuration | Rendered FPS | Mean GPU time | Median window p95 | GPU errors |
| --- | ---: | ---: | ---: | ---: |
| Reference | 19.45 | 52.53 ms | 60.10 ms | 0 |
| Indirect clamp products | 19.40 | 51.67 ms | 58.40 ms | 0 |
| Clamp plus three shader variants | 19.38 | 52.83 ms | 60.65 ms | 0 |
| Clamp plus ray-binning variant | 19.22 | 53.25 ms | 59.85 ms | 0 |

These four runs completed the same route with the same display and graphics settings. The local launcher uses the bridge with the clamp update. The scoped shader translations remain opt-in after the M1 Max measurements.

## Raster follow-up

A separate timestamp run on the M1 Max measured about 21.2 ms per frame in passes at the main internal resolution of 1120 × 624 and 5.3 ms in the 1536 × 6144 depth atlas. The tile survey sampled sizes within the same frames, with Metal's automatic sizing as the reference. For the busiest six-color geometry class, 32 × 16 tiles reduced the mean encoder span by 8.7% and 3.4% in the two survey intervals. The table also selects the measured tile sizes for smaller classes and uses automatic sizing for the depth atlas.

The atlas optimization bounds eligible load/store passes to the last row their recorded scissor rectangles can touch, rounded to full 32-pixel tile rows. In the benchmark one pass used 1,536 rows of its 6,144-row target. The Metal 4 test renders and compares the entire depth texture, including the pixels outside the shortened pass.

| Bridge configuration | Rendered FPS | Mean GPU time | Slowest 5 s window | GPU errors |
| --- | ---: | ---: | ---: | ---: |
| Previous bridge, fresh reference | 19.53 | 52.45 ms | 16.58 FPS | 0 |
| Retuned tiles with bounded depth atlas | 19.52 | 51.41 ms | 17.71 FPS | 0 |
| Retuned tiles alone | 19.35 | 52.80 ms | 16.71 FPS | 0 |

The local 1080p Balanced SDR profile uses the retuned table and bounded atlas. The combined run saved 1.04 ms of mean GPU time versus the fresh reference. The rendered frame counts differed by one frame over 60 seconds. Both 16-bit and 32-bit depth matched byte for byte in the Metal 4 test.

## Florida Driving Sim texture heap follow-up

MetalBridge adapts the per-heap release tracking from Florida Driving Sim v1.6.6. The optional cache mode invalidates capacity hints for heaps with released textures and asks Metal to check capacity again before growing a pool. This change is in the allocator. Every run used the same route, graphics settings, render resolution and output as above. [Florida Driving Sim source](https://codeberg.org/RobinWithoutBatman/florida-driving-sim/src/tag/v1.6.6/scripts/build/metal-bridge-upload.sh)

| Bridge configuration | Rendered FPS | Mean GPU time | Hitches over 100 ms | GPU errors |
| --- | ---: | ---: | ---: | ---: |
| Previously installed bridge | 19.25 | 52.43 ms | 0 | 0 |
| New build, cache mode 1 | 19.23 | 52.97 ms | 0 | 0 |
| New build, cache mode 2 | 19.10 | 52.43 ms | 1 | 0 |

All three runs were valid and comparable. Between the first and last heap samples within each measured drive, mode 1 averaged 109 Metal heap capacity queries per rendered frame and mode 2 averaged 58, a 46% reduction. The local profile defaults to mode 1. Mode 2 is available through `WINMAC_METAL_TEX_HEAP_CACHE` in the launcher’s engine options. The Metal view-pool and batched-release tests passed on M1 Max with Metal API validation enabled.

## Florida Driving Sim render-target compression trial

Florida Driving Sim v1.6.6 allows lossless color render-target compression on Apple7–9 by omitting `PixelFormatView` from eligible targets. The M1 Max trial uses MetalBridge's existing `WINMAC_METAL_RT_COMPRESS=1` with `WINMAC_METAL_VIEW_USAGE=2` and `WINMAC_METAL_VIEW_KEEP=17,18,39,40,41,42,43,53,55,56` to retain the flag for the depth and atomic-capable formats affected by mode 2. In the texture census, the 3840 × 2160 and 2048 × 2048 color targets used `0x5` in the trial, compared with `0x15` in the reference. [Florida Driving Sim texture policy](https://codeberg.org/RobinWithoutBatman/florida-driving-sim/src/tag/v1.6.6/crates/fds-gpu/src/metal/texture.rs) · [Apple Metal texture views](https://developer.apple.com/documentation/metal/mtltextureusage/pixelformatview)

On M1 Max with Metal API validation, the GPU produced byte-identical readback in five test formats (RGBA8Unorm, RGBA16Float, RG11B10Float, RG16Float and R8Unorm) after clear, blend, load and partial redraw. RGBA8Unorm's sRGB view also matched. Four pairs of in-game frames at approximately 8, 21, 35 and 48 seconds showed consistent foliage and overpass shadows. The game captures are from separate runs with dynamic traffic and lighting. Neither visual run contained a full black frame in the luminance samples. Frame-level monitoring flagged 13 brightness events in the reference and 16 in the trial. The trial log showed zero lost-content pixel-format remakes and zero refused pixel-format views.

The signed 60-second 1080p SDR benchmark used 1120 × 624 internal rendering, MetalFX Temporal, and zero generated frames for both runs. The clean performance runs had frame capture disabled.

| Render-target policy | Rendered FPS | Mean GPU time | Hitches over 100 ms | GPU errors |
| --- | ---: | ---: | ---: | ---: |
| Standard | 19.32 | 52.42 ms | 0 | 0 |
| Florida color-target trial | 19.28 | 53.03 ms | 1 | 0 |

Both runs were valid and comparable. The trial produced the same frame rate within the observed variation. The 0.5.1 launcher uses the standard policy by default and exposes the experimental settings in its engine options.

## Fast Track baseline at 1280 × 720 internal

Two local M1 Max runs used the signed 60-second Rush Hour short scene, 1280 × 720 internal rendering with MetalFX Temporal to 1920 × 1080, SDR, Series S, and zero generated frames. The frame-thread priority trial was the only switch difference. The benchmark now derives the displayed median FPS and 1% low from contiguous real-frame presentation timestamps. It includes late callbacks by frame number and computes 1% low as the reciprocal of the mean of the slowest 1% of measured presentation intervals.

| Policy | Mean rendered FPS | Median displayed FPS | Displayed 1% low | Mean GPU time | GPU errors |
| --- | ---: | ---: | ---: | ---: | ---: |
| Standard thread priority | 17.77 | 17.14 | 13.61 | 56.61 ms | 0 |
| Promoted Metal frame threads | 17.88 | 17.14 | 14.35 | 57.09 ms | 0 |

The trial promoted the completion, submit and heap threads. The 1% low improved in this pair. Mean FPS varied by 0.11 and average GPU time increased by 0.48 ms, so the standard priority remains the default. Neither measured interval had a shader translation cache miss.

MetalWatch lists the published 3r1 MetalBridge 0.4.1 D3DMetal entry at 51.3 points and Florida Driving Sim at 92.5. The local measurements use the prepared ViceMac direct Metal bridge and a 60-second scene. MetalWatch specifies approximately 150 seconds for its standard Rush Hour benchmark and asks for source revision, resolution, pacing, peak memory and stability. [Fast Track Race](https://metalwatch-vi.github.io/) · [Benchmark specification](https://metalwatch-vi.github.io/bench/)

- **Raster and geometry.** Prior timestamps put the main-resolution passes at about 21.2 ms per frame and the shadow atlas at 5.3 ms at 1120 × 624. A synthetic M1 Max check matched all pixels for five color formats with explicit replace blending \`(ONE, ZERO, ADD)\` and with blending disabled, including a partial color write mask. The in-game pipeline needs a census of eligible draws and a targeted GPU timing comparison before using that optimization. [Replace-blend notes](https://metalwatch-vi.github.io/playbook/#pat-mullion-830-809-replace-blend-resolve-dedup)
- **Shader translation.** Start with the costly mesh and pixel stages in the main geometry passes. Compare register spills, GPU time and output across the affected shaders. Track cold compilation and cache reuse separately. The earlier uniform first-lane trials did not raise steady whole-route FPS on this chip. [WinMac Metal architecture](https://github.com/sahib453/WinMac/blob/main/docs/metal/ARCHITECTURE.md)
- **Port validation.** Keep per-chip measurements for Rosetta and native ARM64 Wine and cover longer driving, transitions, saves, audio and input. Record the execution stack, macOS build and frame-generation setting for every run. A second Mac can independently reproduce the standard profile and longer stability runs. [MetalWatch M1 results](https://metalwatch-vi.github.io/m1/) · [Benchmark specification](https://metalwatch-vi.github.io/bench/)

## Geometry identity blending and frame generation

The Metal 3 and Metal 4 pipeline builders can bypass blending for a color target in a geometry pipeline with a depth attachment when both the color and alpha equations are exactly \`ONE, ZERO, ADD\`. The shortcut is limited to tested normalized formats at one sample with the original write mask, and exposed as \`WINMAC_METAL_GEOMETRY_REPLACE_BLEND=1\`. Six normalized test formats matched byte for byte with Metal API validation, including sRGB targets and partial write masks. The tests reject float formats, MSAA, alpha-to-coverage and non-replacement blend states. [Metal blending control](https://developer.apple.com/documentation/metal/mtlrenderpipelinecolorattachmentdescriptor/isblendingenabled)

The signed WinMac catalog provides Rush Hour short v1 at 60 seconds. The 150-second VODKA controller includes on-foot combat, multiple vehicles and a car chase, beyond the route primitives supported by the installed WinMac scene runner. The local runs here use Rush Hour short with 1280 × 720 internal rendering, MetalFX Temporal to 1920 × 1080, SDR and zero generated frames for the blending comparison. [WinMac scene format](https://github.com/sahib453/WinMac/blob/main/docs/scenes.md) · [VODKA Rush Hour](https://github.com/mathiash98/vodka-macos/blob/main/docs/macos-rush-hour.md) · [MetalWatch benchmark protocol](https://metalwatch-vi.github.io/bench/)

| Geometry blend policy | Mean rendered FPS | Displayed 1% low | Mean GPU time | GPU errors |
| --- | ---: | ---: | ---: | ---: |
| Standard | 17.82 | 14.35 | 56.68 ms | 0 |
| Optimized replacement | 17.92 | 14.04 | 56.41 ms | 0 |

Both 60-second runs were valid and comparable on the same bridge build, with one diagnostic frame capture each. The optimized run logged a bound replacement pipeline. The captures under the same overpass showed consistent environment geometry, foliage and shadows, with different traffic and car colors across the two runs. Six synthetic format tests matched pixel bytes. The local profile keeps standard blending by default and exposes the shortcut in the engine options.

MetalBridge's 4× selection uses the ViceMac Metal 4 projected-frame path for three intermediate pictures, with a matching bridge and MetalFX Temporal. The separate 720p test on the M1 Max showed 1,017 real pictures and 1,017 at each of the three interpolation positions in 60 seconds, or 67.80 displayed FPS from 16.95 rendered FPS. The engine reported zero GPU errors and 102 render timing hitches over 100 ms. The display trace had one interval over 100 ms. The 4× setting is optional. [ViceMac](https://github.com/Dhwaj1108/ViceMac)

## Projects reviewed

- ViceMac's current launcher update adds game discovery and helper installation. MetalBridge uses the local executable picker and a build based on the prepared checkout. [ViceMac changes](https://github.com/Dhwaj1108/ViceMac/commit/f5360933e1085d56d644eab1792d6f7221020c7d)
- WinMac 0.1.22 includes targeted alias barriers and benchmark privacy improvements. The launcher leaves the existing family-specific alias settings in place and the benchmark exports a separate summary for sharing. [WinMac release](https://github.com/sahib453/WinMac/releases/tag/v0.1.22)
- HybridMac's faster world-hint search is used by generated frames. Its limit on parallel acceleration-structure builds addresses hangs with ray tracing. Hayt's async RT lane also targets ray-tracing work. [HybridMac changes](https://github.com/TheHandsomeShr3k/HybridMac/commit/ec915d9cb2a86d9c32dce9c9cb369603c292b567), [Hayt changes](https://github.com/dartersfloss/hayt/pull/160)
- MetalWatch VI records independent M1 Max results for ZverDVD and separate 1080p results on newer GPUs for Florida Driving Sim. These local runs document this release and can be reproduced for independent verification. [M1 guide](https://metalwatch-vi.github.io/m1/), [MetalWatch VI](https://metalwatch-vi.github.io/)

## Rush Hour standard on M1 Max

MetalBridge 0.5.4 offers the built-in 150-second controller in the Rush Hour menu.
The port follows the original route phases and checks that the title confirms the
required equipment and actions. The runner uses a private save copy.
[VODKA controller source](https://github.com/mathiash98/vodka-macos/tree/033ef6b840d8aa7b7f4bbc51ce8249a813440352/crates/larp-loader/src/rush)

The local Series S tests used an M1 Max with 32 GPU cores and 32 GB of unified
memory, 1280 × 720 internal rendering, MetalFX Temporal to 1920 × 1080, SDR,
stand-in lighting and zero generated frames. Native display intervals from
seconds 18–49 give the city-driving estimates below. Mean GPU time covers
the available benchmark windows before interruption.

| Attempt | City native FPS | City 1% low | Mean GPU time | GPU errors |
|---|---:|---:|---:|---:|
| Initial port | 16.43 | 13.33 | 61.72 ms | 0 |
| Warm repeat | 16.36 | 12.63 | 60.80 ms | 0 |

Both drives stopped near the 62-second mark. The first drive reached three
of the five required actions. The warm repeat reached all five and stopped
when the game had yet to confirm the controller's pistol. The updated runner
checks for the equipment before timing starts. These figures cover only the
city segment before the earlier interruption.

### MetalWatch VI review, 1 January 2027

ZverDVD 0.6.9 reports 21.2 native FPS and 42.3 ms GPU time in its Ultra
Rush Hour test on a 32 GB M1 Max. That run uses 1280 × 720 internal resolution
and 1080p output with HDR. The compatible controller change is confirming
each placement through the game's inventory before sending another input.
MetalBridge keeps the 150-second wall-clock window and the action checks.
[ZverDVD v0.6.9 source and results](https://github.com/Animacustoms/ZverDVD/tree/fa7b336693755f6830d78f00ee8409cf6543adb8)

The runner records the active MetalFX dispatch dimensions, measures native
median, 1% low and intervals over 100 ms from presentation timestamps, and
samples the run's largest process RSS every five seconds. Source runs
record their base revision and whether the checkout is modified. It also records
the host's change in swap usage and the peak thermal level when the bridge
logs one. The benchmark lists the Fairview Kalinga .50 as a separate
loadout when the reference pistol is unavailable.
[MetalWatch VI benchmark protocol](https://metalwatch-vi.github.io/bench/)

ViceMac 0.1.25 reports lower swap usage in its 16 GB profile. The 32 GB M1 Max
run keeps its existing memory profile. The existing bridge already submits
through Metal 4 on this Mac.
[MetalWatch VI technical update](https://metalwatch-vi.github.io/)

The BareMetalVI proposal merges adjacent mesh draws that share a pipeline and
differ only in root constants. The author measured 114.0 → 94.6 ms per frame
in one scene on M1 Max. It needs coordinated changes to the mesh and pixel
shader translation as well as indirect draw encoding on Apple7 and Apple8.
[BareMetalVI measurement](https://github.com/BareMetalVI/BareMetalVI/issues/1233) · [Implementation PR](https://github.com/BareMetalVI/BareMetalVI/pull/1234)

The diagnostic drive with the carried Fairview Kalinga .50 reached the
150-second marker and the highway finish with both detonations confirmed.
One of the five initial placements was missed. The run is unscored.
It recorded 2,450 real frames at 16.33 FPS, a 17.14 FPS presentation median,
an 11.63 FPS 1% low, two presentation intervals over 100 ms and zero GPU
errors. Actual dispatch was 1280 × 720 to 1920 × 1080 in SDR, with zero
generated frames. The largest sampled process RSS was 9,554 MiB. System
swap usage stayed level and logged thermal pressure stayed nominal.

### Complete 150-second runs

The controller now equips the original 15-round pistol in the private save
copy after the game enters free roam. The game confirmed five C4 placements
in the first sequence and three in the second, both detonations, both bursts
from the pistol and the finish. The benchmark confirmed MetalFX Temporal
at 1280 × 720 to 1920 × 1080 in SDR with zero generated frames.

| Run | Real frames | Mean FPS | Presentation median | 1% low | Presentation intervals over 100 ms | Mean GPU time | GPU errors |
|---|---:|---:|---:|---:|---:|---:|---:|
| Reference pistol | 2,463 | 16.42 | 17.14 | 12.30 | 1 | 60.73 ms | 0 |
| Reference pistol, warm repeat | 2,446 | 16.31 | 17.14 | 11.90 | 0 | 61.17 ms | 0 |

The reference run is valid for local analysis. Two speed losses near second
115 made it ineligible for a comparable score. The warm repeat completed
without route disturbances and generated the comparable evidence JSON.
The city segment averaged 16.48 FPS and 16.39 FPS, respectively. The largest
sampled process RSS was 9,563 MiB and 9,904 MiB, respectively. System swap
usage stayed level and logged thermal pressure stayed nominal in both runs.

### Metal 4 direct mesh draw pairs, 0.6.0

The opt-in MetalBridge adaptation merges pairs of adjacent, compatible
direct mesh draws in a depth-only pass. The Metal 4 synthetic scene produced
an identical depth buffer with the separate and paired draws. The first
game run stopped at the vehicle entry at second 18. The warm repeat
completed the reference combat and the full 150 seconds with no route
disturbances. The log reported at least 70,000 merged pairs from startup.

| Complete Rush Hour run | Native FPS | City FPS | Median FPS | 1% low | Presentation intervals over 100 ms | Mean GPU time | GPU errors |
|---|---:|---:|---:|---:|---:|---:|---:|
| Previous comparable reference | 16.31 | 16.39 | 17.14 | 11.90 | 0 | 61.17 ms | 0 |
| 0.6.0 warm run with pairs | 16.48 | 16.57 | 17.14 | 11.58 | 4 | 60.53 ms | 0 |

Both use the same M1 Max, Series S with 1280 × 720 internal and 1920 × 1080
output, MetalFX Temporal, SDR and zero generated frames. The largest
sampled process RSS reached 10,572 MiB in the paired run, about 668 MiB above
the previous reference. System swap usage stayed level and thermal pressure
stayed nominal. The difference in mean FPS was 0.17 across these two runs.
The switch remains opt-in.
[Release evidence](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.6.0) · [BareMetalVI source](https://github.com/BareMetalVI/BareMetalVI/pull/1234)

### Metal 4 indirect mesh draw pairs, 0.6.1

The M1 Max completed a comparable run with both pairing switches enabled.
Rush Hour ran for 150 seconds with the reference pistol at 1280 × 720
internal rendering, 1920 × 1080 SDR output, MetalFX Temporal and zero
generated frames. The Metal bridge logged at least 460,036 combined
indirect pairs from process startup.

| Same build and settings | Native mean | City mean | Median presentation | 1% low | GPU mean | GPU errors |
|---|---:|---:|---:|---:|---:|---:|
| Direct and indirect pairs | 16.25 FPS | 16.42 FPS | 17.14 FPS | 11.07 FPS | 61.47 ms | 0 |
| Direct pairs only | 16.38 FPS | 16.36 FPS | 17.14 FPS | 12.30 FPS | 60.98 ms | 0 |

Both routes had zero reported disturbances. Two presentation intervals
exceeded 100 ms with indirect pairing and zero in the control. The largest
sampled process RSS was 9,658 MiB and 9,371 MiB, respectively. System swap
usage stayed level and logged thermal pressure stayed nominal. The indirect
switch stays off by default. In this comparison it made little difference
to the city mean and lowered the 1% low.
[Release evidence](https://github.com/fabriziodee/3r1-MetalBridge/releases/tag/v0.6.1)
