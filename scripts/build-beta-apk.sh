#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Build the POCO X8 Pro 0.8.1b APK on Linux/WSL using guest components built on a Mac.
set -Eeuo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT"

usage() {
  echo "Usage: $0 /path/to/mac-components.tar.gz" >&2
  echo "The archive is produced by the iDroid 0.8.1b macOS component build." >&2
  exit 2
}

[[ $# -eq 1 && -s "$1" ]] || usage
ARCHIVE=$(realpath "$1")
case "$(uname -s)" in
  Linux) ;;
  *) echo "Use Linux or WSL2 (not native Windows or macOS) for this Android build." >&2; exit 2 ;;
esac

export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export ANDROID_NDK="${ANDROID_NDK:-$ANDROID_HOME/ndk/29.0.14206865}"
export VERSION_NAME=0.8.1b
export VERSION_CODE=802
# Keep peak memory reasonable on the project's 8-core / 16 GB desktop target.
export CMAKE_BUILD_PARALLEL_LEVEL="${CMAKE_BUILD_PARALLEL_LEVEL:-6}"
export CARGO_BUILD_JOBS="${CARGO_BUILD_JOBS:-6}"

need() { command -v "$1" >/dev/null 2>&1 || { echo "Missing required command: $1" >&2; exit 1; }; }
for cmd in cmake ninja java javac go git python3 rustup cargo tar unzip zip realpath; do need "$cmd"; done
[[ -d "$ANDROID_NDK" ]] || { echo "Android NDK 29 not found: $ANDROID_NDK" >&2; exit 1; }
[[ -f "$ANDROID_HOME/platforms/android-36/android.jar" ]] || { echo "Android SDK platform 36 is missing under $ANDROID_HOME" >&2; exit 1; }
BT=$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)
[[ -x "$BT/apksigner" && -x "$BT/aapt2" && -x "$BT/d8" ]] || { echo "Android build-tools are incomplete under $ANDROID_HOME" >&2; exit 1; }

echo "[1/6] Restoring iOS/guest components built on macOS"
tar -tzf "$ARCHIVE" >/dev/null
tar -xzf "$ARCHIVE" -C "$ROOT"
[[ -s build/gpu/bundle/reims-graphics.bundle/reims-graphics ]] || { echo "GPU Metal bundle missing from archive" >&2; exit 1; }
[[ -s build/camera/ISP.mediacapture ]] || { echo "Camera provider missing from archive" >&2; exit 1; }
[[ -x build/guest-audio/iDroidAudio.driver/iDroidAudio ]] || { echo "iOS audio driver missing from archive" >&2; exit 1; }
[[ -x build/guest-dns/idroid-dns ]] || { echo "DNS daemon missing from archive" >&2; exit 1; }
[[ -x build/guest-installer/idroid-installd ]] || { echo "Installer daemon missing from archive" >&2; exit 1; }

echo "[2/6] Fetching and preparing the pinned GPU sources"
scripts/gpu-sources.sh
(
  cd work/src/reims-vgpu
  rustup toolchain install
  rustup target add aarch64-linux-android
)

echo "[3/6] Building the Android GPU library and host (Mali uses its system driver)"
scripts/build-gpu.sh lib host

echo "[4/6] Building the A725 kernel"
scripts/build.sh

echo "[5/6] Packaging the APK"
scripts/build-apk.sh

APK=build/apk/idroid.apk
[[ -s "$APK" ]] || { echo "APK was not produced" >&2; exit 1; }
"$BT/apksigner" verify "$APK"
unzip -Z1 "$APK" | grep -Fxq 'lib/arm64-v8a/libgpuhost.so'
unzip -Z1 "$APK" | grep -Fxq 'lib/arm64-v8a/libreims_vgpu.so'
unzip -Z1 "$APK" | grep -Fxq 'lib/arm64-v8a/libreims_vgpu_compile.so'
unzip -Z1 "$APK" | grep -Fq 'assets/gpu/reims-graphics.bundle/reims-graphics'
unzip -Z1 "$APK" | grep -Fxq 'assets/camera/ISP.mediacapture'
unzip -Z1 "$APK" | grep -Fxq 'assets/audio/iDroidAudio.driver/iDroidAudio'
unzip -Z1 "$APK" | grep -Fxq 'assets/daemons/idroid-dns'
unzip -Z1 "$APK" | grep -Fxq 'assets/daemons/idroid-installd'

echo "[6/6] Writing checksum"
sha256sum "$APK" | tee "$APK.sha256"
echo "Build complete: $ROOT/$APK"
