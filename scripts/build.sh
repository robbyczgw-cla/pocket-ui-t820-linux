#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Copyright (c) 2026 Robby Czesany
#
# Reproducible mainline Linux 6.18.55 kernel build for Anbernic RG556 (Unisoc T820 / UMS9620).
# Builds Image, Image.lk, in-tree kernel modules, out-of-tree RG556 audio modules,
# the GPU device tree overlay, and optionally an Android v4 boot.img when --ramdisk is given.
set -euo pipefail

KERNEL_VER="6.18.55"
KERNEL_URL="https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-${KERNEL_VER}.tar.xz"
KERNEL_SHA256="f410638061a165c12f42ab871d2f3fcd525515359b5faeee80969cff84524df9"

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK_DIR=""
OUT_DIR=""
LINUX_TARBALL=""
LINUX_SRC=""
FIRMWARE_DIR="/lib/firmware"
NO_EXTRA_FIRMWARE=0
RAMDISK=""
OS_VERSION="0x1a000178"
PARTITION_SIZE="67108864"
CROSS_COMPILE="${CROSS_COMPILE:-aarch64-linux-gnu-}"
JOBS="${JOBS:-$(nproc)}"
LOCALVERSION="${LOCALVERSION:--v19h}"
BUILD_VER="${BUILD_VER:-239}"
BUILD_TS="${BUILD_TS:-2026-11-30 13:05:00 UTC}"
BUILD_USER="${KBUILD_BUILD_USER:-pocketui}"
BUILD_HOST="${KBUILD_BUILD_HOST:-rg556-rocknix}"

usage() {
    cat <<EOF
Usage: $(basename "$0") [options]

Options:
  --work-dir DIR         Working directory for unpacked source and Kbuild output (default: ./build/work)
  --out-dir DIR          Output directory for Image, Image.lk, modules, dtbo, boot.img (default: ./build/out)
  --linux-tarball FILE   Path to linux-${KERNEL_VER}.tar.xz (downloaded if omitted and --linux-src unset)
  --linux-src DIR        Use an already unpacked, unpatched linux-${KERNEL_VER} source tree (copied into work-dir)
  --firmware-dir DIR     Directory holding regulatory.db and regulatory.db.p7s (default: /lib/firmware)
  --no-extra-firmware    Build without embedding regulatory.db into the kernel image
  --ramdisk FILE         Optional initramfs archive to pack boot.img (Android boot header v4)
  --os-version HEX       Android boot header os_version field (default: ${OS_VERSION})
  --cross-compile PFX    Cross-compiler prefix (default: ${CROSS_COMPILE})
  --jobs N               Parallel make jobs (default: ${JOBS})
  --localversion STR     Extra LOCALVERSION suffix (default: ${LOCALVERSION})
  --build-ver N          KBUILD_BUILD_VERSION (default: ${BUILD_VER})
  --build-ts STR         KBUILD_BUILD_TIMESTAMP (default: "${BUILD_TS}")
  -h, --help             Show this help
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --work-dir) WORK_DIR="$2"; shift 2 ;;
        --out-dir) OUT_DIR="$2"; shift 2 ;;
        --linux-tarball) LINUX_TARBALL="$2"; shift 2 ;;
        --linux-src) LINUX_SRC="$2"; shift 2 ;;
        --firmware-dir) FIRMWARE_DIR="$2"; shift 2 ;;
        --no-extra-firmware) NO_EXTRA_FIRMWARE=1; shift ;;
        --ramdisk) RAMDISK="$2"; shift 2 ;;
        --os-version) OS_VERSION="$2"; shift 2 ;;
        --cross-compile) CROSS_COMPILE="$2"; shift 2 ;;
        --jobs) JOBS="$2"; shift 2 ;;
        --localversion) LOCALVERSION="$2"; shift 2 ;;
        --build-ver) BUILD_VER="$2"; shift 2 ;;
        --build-ts) BUILD_TS="$2"; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
done

WORK_DIR="${WORK_DIR:-$REPO_ROOT/build/work}"
OUT_DIR="${OUT_DIR:-$REPO_ROOT/build/out}"
mkdir -p "$WORK_DIR" "$OUT_DIR"
WORK_DIR="$(cd "$WORK_DIR" && pwd)"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

SRC_TREE="$WORK_DIR/linux-${KERNEL_VER}"
KBUILD_OUT="$WORK_DIR/kbuild"
EXTMOD_WORK="$WORK_DIR/extmod-audio"

if [ ! -f "$SRC_TREE/.rg556-patched" ]; then
    rm -rf "$SRC_TREE"
    if [ -n "$LINUX_SRC" ]; then
        echo "[1/6] Copying Linux ${KERNEL_VER} source from $LINUX_SRC..."
        cp -a "$LINUX_SRC" "$SRC_TREE"
    else
        if [ -z "$LINUX_TARBALL" ]; then
            LINUX_TARBALL="$WORK_DIR/linux-${KERNEL_VER}.tar.xz"
            if [ ! -f "$LINUX_TARBALL" ]; then
                echo "[1/6] Downloading $KERNEL_URL..."
                curl -fL --retry 3 -o "$LINUX_TARBALL" "$KERNEL_URL"
            fi
        fi
        echo "[1/6] Verifying SHA-256 of $LINUX_TARBALL..."
        got_sha="$(sha256sum "$LINUX_TARBALL" | awk '{print $1}')"
        if [ "$got_sha" != "$KERNEL_SHA256" ]; then
            echo "SHA-256 mismatch for $LINUX_TARBALL: got $got_sha, expected $KERNEL_SHA256" >&2
            exit 1
        fi
        echo "[1/6] Extracting $LINUX_TARBALL..."
        tar -xf "$LINUX_TARBALL" -C "$WORK_DIR"
    fi

    echo "[2/6] Applying $(wc -l < "$REPO_ROOT/patches/series") patches from patches/series..."
    while IFS= read -r p; do
        [ -n "$p" ] || continue
        case "$p" in '#'*) continue ;; esac
        patch -d "$SRC_TREE" -p1 --batch --forward --silent < "$REPO_ROOT/patches/$p"
    done < "$REPO_ROOT/patches/series"
    touch "$SRC_TREE/.rg556-patched"
else
    echo "[1-2/6] Reusing already patched source tree in $SRC_TREE"
fi

echo "[3/6] Preparing kernel configuration..."
mkdir -p "$KBUILD_OUT"
cp "$REPO_ROOT/configs/rg556_defconfig" "$KBUILD_OUT/.config"

if [ "$NO_EXTRA_FIRMWARE" -eq 1 ]; then
    sed -i \
        -e 's|^CONFIG_EXTRA_FIRMWARE=.*|CONFIG_EXTRA_FIRMWARE=""|' \
        -e 's|^CONFIG_EXTRA_FIRMWARE_DIR=.*|CONFIG_EXTRA_FIRMWARE_DIR=""|' \
        "$KBUILD_OUT/.config"
else
    if [ ! -f "$FIRMWARE_DIR/regulatory.db" ] || [ ! -f "$FIRMWARE_DIR/regulatory.db.p7s" ]; then
        echo "Missing regulatory.db or regulatory.db.p7s in $FIRMWARE_DIR" >&2
        echo "Pass --firmware-dir DIR (with wireless-regdb files) or --no-extra-firmware." >&2
        exit 1
    fi
    # Copy the files into the source tree and use a relative directory (Kbuild resolves it
    # against srctree): the .config embedded in the kernel (IKCONFIG) then names no host path.
    mkdir -p "$SRC_TREE/firmware"
    cp "$FIRMWARE_DIR/regulatory.db" "$FIRMWARE_DIR/regulatory.db.p7s" "$SRC_TREE/firmware/"
    sed -i 's|^CONFIG_EXTRA_FIRMWARE_DIR=.*|CONFIG_EXTRA_FIRMWARE_DIR="firmware"|' "$KBUILD_OUT/.config"
fi

export KBUILD_BUILD_USER="$BUILD_USER"
export KBUILD_BUILD_HOST="$BUILD_HOST"
export KBUILD_BUILD_VERSION="$BUILD_VER"
export KBUILD_BUILD_TIMESTAMP="$BUILD_TS"

KMAKE=(
    make -C "$SRC_TREE" O="$KBUILD_OUT"
    ARCH=arm64
    CROSS_COMPILE="$CROSS_COMPILE"
    RUSTC=/bin/false
    LOCALVERSION="$LOCALVERSION"
    -j"$JOBS"
)

"${KMAKE[@]}" olddefconfig

echo "[4/6] Building arm64 Image and in-tree modules (-j${JOBS})..."
"${KMAKE[@]}" Image modules

echo "[5/6] Building out-of-tree RG556 audio modules..."
rm -rf "$EXTMOD_WORK"
mkdir -p "$EXTMOD_WORK/card"
cp "$REPO_ROOT/extmod-audio/Kbuild" \
   "$REPO_ROOT/extmod-audio/gen.py" \
   "$REPO_ROOT/extmod-audio/noexport.h" \
   "$REPO_ROOT/extmod-audio/rg556-audio-pin.c" \
   "$EXTMOD_WORK/"
cp "$REPO_ROOT/extmod-audio/card/rg556-stubs.c" "$EXTMOD_WORK/card/"
RG556_DMA_STEP=1 python3 -I "$EXTMOD_WORK/gen.py" "$SRC_TREE" >/dev/null
"${KMAKE[@]}" M="$EXTMOD_WORK" modules

echo "[6/6] Collecting build outputs into $OUT_DIR..."
cp "$KBUILD_OUT/arch/arm64/boot/Image" "$OUT_DIR/Image"
cp "$KBUILD_OUT/.config" "$OUT_DIR/rg556.config"
cp "$KBUILD_OUT/Module.symvers" "$OUT_DIR/Module.symvers"
python3 -I "$REPO_ROOT/scripts/wrap-image.py" "$OUT_DIR/Image" "$OUT_DIR/Image.lk"

rm -rf "$OUT_DIR/modules" "$OUT_DIR/audio-modules"
mkdir -p "$OUT_DIR/modules" "$OUT_DIR/audio-modules"
"${KMAKE[@]}" INSTALL_MOD_PATH="$OUT_DIR/modules" INSTALL_MOD_STRIP=1 modules_install >/dev/null
rel="$(cat "$KBUILD_OUT/include/config/kernel.release")"
rm -f "$OUT_DIR/modules/lib/modules/$rel/build" "$OUT_DIR/modules/lib/modules/$rel/source"

mkdir -p "$OUT_DIR/audio-modules/$rel"
for ko in "$EXTMOD_WORK"/*.ko; do
    "${CROSS_COMPILE}strip" --strip-debug -o "$OUT_DIR/audio-modules/$rel/$(basename "$ko")" "$ko"
done

if command -v dtc >/dev/null 2>&1; then
    cpp -nostdinc -I "$SRC_TREE/include" -undef -x assembler-with-cpp \
        "$REPO_ROOT/dts/rg556-gpu.dtso" "$WORK_DIR/rg556-gpu.dts.pp"
    dtc -@ -I dts -O dtb -o "$OUT_DIR/rg556-gpu.dtbo" "$WORK_DIR/rg556-gpu.dts.pp"
fi

if [ -n "$RAMDISK" ]; then
    python3 -I "$REPO_ROOT/scripts/mkbootimg-v4.py" \
        "$OUT_DIR/Image.lk" "$RAMDISK" "$OS_VERSION" "$OUT_DIR/boot.img" "$PARTITION_SIZE"
fi

echo "Done (release: $rel, version: #${BUILD_VER} ${BUILD_TS})"
sha256sum "$OUT_DIR/Image" "$OUT_DIR/Image.lk" $([ -f "$OUT_DIR/boot.img" ] && echo "$OUT_DIR/boot.img")
