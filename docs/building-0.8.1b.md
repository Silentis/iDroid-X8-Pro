# Building iDroid 0.8.1b for the POCO X8 Pro

This beta splits the work by toolchain:

- macOS builds the iOS guest components that require Apple's SDKs.
- Linux or WSL2 builds the Android arm64 kernel, GPU host, Vulkan bridge and APK.
- The APK uses the phone's own Mali Vulkan driver. Do not build or bundle Mesa Turnip for this device: Turnip is the Adreno driver path.

## 1. Build the Mac-only components

On a Mac with Xcode and command-line tools installed, check out this branch and run:

```sh
scripts/gpu-sources.sh
RVG_COMMITTED_METALLIBS=1 scripts/build-gpu.sh bundle
scripts/build-camera.sh
scripts/build-audio.sh
scripts/build-dns.sh
scripts/build-installer.sh
```

Package the outputs from the repository root:

```sh
tar -czf mac-components.tar.gz \
  build/gpu/bundle build/gpu/bundle-watch build/gpu/bundle-mac \
  build/camera build/guest-audio build/guest-audio-mac \
  build/guest-dns build/guest-installer
```

Transfer `mac-components.tar.gz` to the Linux/WSL2 build machine. It contains compiled project components, not Apple firmware.

## 2. Build the APK on Linux or WSL2

Install the Android SDK platform 36, Android build-tools, NDK 29.0.14206865, CMake, Ninja, a JDK, Go, Git, Python 3, Rustup and the usual archive utilities. Set `ANDROID_HOME` to the SDK directory if it is not `~/Android/Sdk`.

From the repository root:

```sh
chmod +x scripts/build-beta-apk.sh
scripts/build-beta-apk.sh /path/to/mac-components.tar.gz
```

The script restores the Mac-built components, fetches the pinned and patched GPU sources, builds the Android GPU library and host, builds the A725 kernel, packages the APK, checks that the GPU and guest components are actually inside it, verifies the APK signature and writes a SHA-256 checksum.

The script intentionally does not build Turnip. The POCO X8 Pro has a Mali GPU, while this repository's Turnip integration is for Adreno. The app will use the phone's system Vulkan driver; whether that driver meets metal2vulkan's feature floor still has to be confirmed on the physical phone.

## 3. GitHub Actions

The `iDroid 0.8.1b Beta APK` workflow follows the same split. Its macOS job builds the complete set of Apple-SDK guest components and uploads them as an artifact; the Ubuntu job builds and packages the Android side. The macOS job is the only part that needs an Apple runner.

## Validation

A successful APK build proves that the required components were packaged. It does not prove that the Mali driver is accepted or that hardware rendering works on the POCO X8 Pro. After installation, check the app's GPU host log and iOS boot log, confirm the GPU path actually starts, then compare frame pacing and CPU/temperature readings against the previous build. Keep the previous APK available for rollback.
