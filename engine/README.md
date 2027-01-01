# MetalBridge native engine

The engine overlay applies to the compatible ViceMac checkout at
`2aba98d7a7d0e6a0c52474f295c14941ff5357c8`. It includes output-specific
Metal tile rules, temporal colour fixes and Rush Hour evidence export.
[Compatible source revision](https://github.com/Dhwaj1108/ViceMac/tree/2aba98d7a7d0e6a0c52474f295c14941ff5357c8) · [Credits](../NOTICE)

## Build and select the native engine

1. Prepare ViceMac using its setup guide. For a fresh native setup, start from the compatible revision.

   ```sh
   git clone https://github.com/Dhwaj1108/ViceMac.git
   git -C ViceMac checkout 2aba98d7a7d0e6a0c52474f295c14941ff5357c8
   cd ViceMac
   ./setup.sh
   ```

2. From the MetalBridge repository, point its engine build script at the prepared checkout.

   ```sh
   bash engine/build.sh '/path/to/ViceMac'
   ```

3. Open MetalBridge, choose the prepared checkout as the engine, and select
   the executable from your own installation. Choose **Check** to verify setup,
   then **Play** or **Rush Hour → 150 s**.

The build compiles the Rust runtime and the native bridge. MetalBridge selects `target/metalbridge-native` from that checkout for MetalFX and Rush Hour. The separately installed FSR 4 bridge continues to use ViceMac's usual setup.

The build takes no title files. Choose your local title executable in the launcher before playing or running a benchmark.

## Direct mesh draw pairing

On Apple GPU families 7 and 8, `WINMAC_METAL_MERGE_MESH_DRAWS=1` opts into
the Metal 4 draw-pair experiment. It combines eligible adjacent direct mesh
draws in a single depth pass. Each mesh thread group looks up its original
group coordinate and constants in a table. The bridge checks that resource
bindings, pipeline and raster state can be shared. The regular path handles
indirect draws and passes with color, fragment programs, or stencil.

On the M1 Max, a synthetic Metal 4 test compared both routes on 2,403 drawn
pixels and checked the complete depth buffer byte for byte. Run it from
the patched engine with `sh tools/macos/tests/mesh-draw-pairs.sh`.
[BareMetalVI source and attribution](https://github.com/BareMetalVI/BareMetalVI/pull/1234)
