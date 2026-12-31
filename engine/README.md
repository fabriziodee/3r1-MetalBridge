# MetalBridge native engine

The engine overlay applies to the prepared ViceMac checkout at `2aba98d7a7d0e6a0c52474f295c14941ff5357c8`. It includes the output-specific Metal tile rules, temporal colour fixes and the Rush Hour evidence export. See [NOTICE](../NOTICE) for upstream credits.

From the MetalBridge repository, point the build script at the prepared checkout. The checkout needs the tools and prerequisites documented by ViceMac.

```sh
bash engine/build.sh '/path/to/ViceMac'
```

The build compiles the Rust runtime and the native bridge. MetalBridge selects `target/metalbridge-native` from that checkout for MetalFX and Rush Hour. The separately installed FSR 4 bridge continues to use ViceMac's usual setup.

The build takes no title files. Choose your local title executable in the launcher before playing or running a benchmark.
