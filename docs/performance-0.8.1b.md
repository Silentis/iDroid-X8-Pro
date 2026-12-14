# iDroid 0.8.1b beta: A725 performance pass

This branch is a device-targeted experiment for Cortex-A725 Android hosts.

## Changes

- Removes duplicate top-level CMake configuration.
- Keeps Cortex-A725 code generation, -O3, ThinLTO and dead-section elimination for ikernel.
- Leaves the NDK's stack-protector and FORTIFY defaults enabled.
- Builds gpu-host with Cortex-A725, -O3, ThinLTO, frame-pointer omission and section-level dead-code elimination.
- Keeps the existing Rust A725/ThinLTO profile unchanged.

These flags are hypotheses, not a measured FPS claim. They can reduce host-side CPU overhead; they do not make the Mali shader cores faster or guarantee higher sustained frame rates.

## Why the bundle has its own job

The iOS Metal guest bundle is built with Apple's iOS/watchOS SDKs through xcrun. It cannot be produced on the Ubuntu Android-native build runner. The beta workflow therefore builds the bundle on macOS, transfers it as an artifact, and packages it with the Android build.

## Device validation

After installing the beta and confirming that the GPU path actually starts:

1. Let the phone cool and settle after boot. Do not compare a freshly booted run with a settled run.
2. Keep the same guest, resolution, scale, display refresh rate and Android power mode.
3. Run `gpu/perf/boot-wait.sh`, then `gpu/perf/cpu.sh 10`.
4. Run `gpu/perf/drag.sh home` several times and retain the glass frame count, median/p95/p99/max frame gaps, CPU use and temperature.
5. Repeat the exact sequence on the previous build. Compare medians across multiple runs, not a single best run.
6. Check for visual corruption, failed pipelines, crashes and thermal throttling before treating a faster short run as a win.

The build is not validated on the POCO X8 Pro until it has been installed and measured on the physical device. Keep the previous APK available for rollback.
