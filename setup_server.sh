#!/usr/bin/env bash
set -euo pipefail

# Idempotent LineageOS 24.0 (Android 17) + Linux 6.12 build-server bootstrapper
# Device: Infinix HOT 40 Pro (X6837 / MT6789)
# Track:  staging (drtechn27/local_manifests-6.12)

MANIFEST_BRANCH="${MANIFEST_BRANCH:-staging}"
ROM_DIR="${ROM_DIR:-$HOME/lineage-24.0-k612}"
KERNEL_WS="${KERNEL_WS:-$HOME/x6837-k612}"
JOBS="${JOBS:-$(nproc)}"
SKIP_BUILD="${SKIP_BUILD:-0}"

echo "==> [1/5] Preparing ROM workspace at $ROM_DIR (track: $MANIFEST_BRANCH)"
mkdir -p "$ROM_DIR"
cd "$ROM_DIR"

if [[ ! -d .repo ]]; then
    repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs
fi

if [[ -d .repo/local_manifests/.git ]]; then
    git -C .repo/local_manifests fetch origin
    git -C .repo/local_manifests checkout "$MANIFEST_BRANCH"
    git -C .repo/local_manifests pull --ff-only origin "$MANIFEST_BRANCH"
else
    rm -rf .repo/local_manifests
    git clone -b "$MANIFEST_BRANCH" https://github.com/drtechn27/local_manifests-6.12.git .repo/local_manifests
fi

echo "==> [2/5] Syncing LineageOS 24.0 + X6837 6.12 trees..."
repo sync -c --no-clone-bundle --no-tags -j"$JOBS"

echo "==> [3/5] Checking Linux 6.12 kernel artifacts in device/infinix/X6837-kernel..."
if [[ ! -s device/infinix/X6837-kernel/Image.gz ]]; then
    REL_URL="https://github.com/drtechn27/device_infinix_X6837-kernel-6.12/releases/download/kernel-6.12-${MANIFEST_BRANCH}/x6837-kernel-6.12-${MANIFEST_BRANCH}.tar.zst"
    if curl -fsIL "$REL_URL" >/dev/null 2>&1; then
        echo "    Downloading prebuilt Linux 6.12 kernel from GitHub Release ($REL_URL)..."
        curl -fsSL "$REL_URL" | tar -I zstd -xf - -C device/infinix/X6837-kernel
    fi
fi
if [[ ! -s device/infinix/X6837-kernel/Image.gz ]]; then
    echo "    Prebuilt Release unavailable. Building Linux 6.12 kernel via x6837_kernel_manifest-6.12..."
    mkdir -p "$KERNEL_WS"
    pushd "$KERNEL_WS" >/dev/null
    if [[ ! -d .repo ]]; then
        repo init -u https://github.com/drtechn27/x6837_kernel_manifest-6.12.git -b "$MANIFEST_BRANCH" -m default.xml --git-lfs
    fi
    repo sync -c --no-clone-bundle --no-tags -j"$JOBS"
    if [[ -d .build-scripts/.git ]]; then
        git -C .build-scripts pull --ff-only origin "$MANIFEST_BRANCH"
    else
        rm -rf .build-scripts
        git clone -b "$MANIFEST_BRANCH" https://github.com/drtechn27/x6837_kernel_manifest-6.12.git .build-scripts
    fi
    KERNEL_WS="$KERNEL_WS" OUT_KERNEL_REPO="$ROM_DIR/device/infinix/X6837-kernel" ./.build-scripts/build_kernel.sh
    popd >/dev/null
else
    echo "    Found existing device/infinix/X6837-kernel/Image.gz — skipping kernel build."
fi

echo "==> [4/5] Configuring ccache..."
export USE_CCACHE=1
export CCACHE_EXEC="$(command -v ccache || true)"
if [[ -n "$CCACHE_EXEC" ]]; then
    export CCACHE_DIR="${CCACHE_DIR:-$HOME/.ccache}"
    CURRENT_MAX="$("$CCACHE_EXEC" -p 2>/dev/null | awk '/max_size/ {print $NF; exit}' || true)"
    if [[ -z "$CURRENT_MAX" || "$CURRENT_MAX" == "0" || "$CURRENT_MAX" == "5.0G" ]]; then
        "$CCACHE_EXEC" -M 50G >/dev/null || true
    else
        echo "    Preserving existing ccache max_size ($CURRENT_MAX)."
    fi
else
    echo "    WARN: ccache not installed; continuing without ccache."
fi

if [[ "$SKIP_BUILD" == "1" ]]; then
    echo "==> SKIP_BUILD=1 set; workspace sync & kernel prep complete."
    exit 0
fi

echo "==> [5/5] Building LineageOS 24.0 for X6837..."
set +u
source build/envsetup.sh
breakfast X6837
mka bacon
