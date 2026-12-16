#!/usr/bin/env bash
#
# Prepare the Zine Kernel Optimized defconfig from the pinned Rio kernel source.
# This script only prepares and verifies the kernel build configuration. It does
# not compile the kernel; a full build needs the Android clang toolchain and
# enough RAM/disk for LTO.
#
# Usage:
#   scripts/internal/prepare_zine_kernel_config.sh <kernel-source-dir> [output-config]

set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
KERNEL_SRC="${1:-$SRC_DIR/kernel-src}"
OUT_CONFIG="${2:-$SRC_DIR/out/zine_kernel_defconfig}"

PINNED_COMMIT="176ef0d6a6e865bc40e9ae656828c8e557b8d141"
EXPECTED_LOCALVERSION='CONFIG_LOCALVERSION="-Zine-Kernel-Optimized-@ZineFather-7"'

if [ ! -d "$KERNEL_SRC/arch/arm64/configs" ]; then
    echo "Kernel source not found: $KERNEL_SRC" >&2
    exit 1
fi

if [ -d "$KERNEL_SRC/.git" ]; then
    ACTUAL_COMMIT="$(git -C "$KERNEL_SRC" rev-parse HEAD)"
    if [ "$ACTUAL_COMMIT" != "$PINNED_COMMIT" ]; then
        echo "Warning: kernel source HEAD is $ACTUAL_COMMIT, expected $PINNED_COMMIT" >&2
    fi
fi

for fragment in \
    "$KERNEL_SRC/arch/arm64/configs/rio_defconfig" \
    "$KERNEL_SRC/arch/arm64/configs/a52sxq.config" \
    "$SRC_DIR/target/a52sxq/kernel/zine-kernel-branding.config"; do
    if [ ! -f "$fragment" ]; then
        echo "Missing kernel config fragment: $fragment" >&2
        exit 1
    fi
done

mkdir -p "$(dirname "$OUT_CONFIG")"
{
    cat \
        "$KERNEL_SRC/arch/arm64/configs/rio_defconfig" \
        "$KERNEL_SRC/arch/arm64/configs/a52sxq.config" \
        | grep -Ev '^(CONFIG_LOCALVERSION=|CONFIG_LOCALVERSION_AUTO=|# CONFIG_LOCALVERSION_AUTO is not set)'
    cat "$SRC_DIR/target/a52sxq/kernel/zine-kernel-branding.config"
} > "$OUT_CONFIG"

grep -Fxq "$EXPECTED_LOCALVERSION" "$OUT_CONFIG" || {
    echo "CONFIG_LOCALVERSION branding check failed" >&2
    exit 1
}
if grep -Eq '^CONFIG_LOCALVERSION_AUTO=y' "$OUT_CONFIG"; then
    echo "CONFIG_LOCALVERSION_AUTO must stay disabled" >&2
    exit 1
fi

echo "Prepared Zine Kernel Optimized config: $OUT_CONFIG"
echo "Release string will be: 5.4.290-Zine-Kernel-Optimized-@ZineFather-7"
echo "Build example (requires the pinned Android clang toolchain):"
echo "  make -C \"$KERNEL_SRC\" O=\"$SRC_DIR/out/kernel\" ARCH=arm64 \\"
echo "       CC=clang CLANG_TRIPLE=aarch64-linux-gnu- \\"
echo "       CROSS_COMPILE=aarch64-linux-gnu- zine_kernel_defconfig"
echo "  make -C \"$KERNEL_SRC\" O=\"$SRC_DIR/out/kernel\" ARCH=arm64 \\"
echo "       CC=clang CLANG_TRIPLE=aarch64-linux-gnu- \\"
echo "       CROSS_COMPILE=aarch64-linux-gnu- -j\$(nproc) Image"
