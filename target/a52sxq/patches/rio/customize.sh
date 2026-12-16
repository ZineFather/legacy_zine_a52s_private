rm -f "$WORK_DIR/kernel/"*.img

LOG "- Replacing kernel binaries with Zine Kernel Optimized (Rio 5.4.290 base)"
cp -fa "$SRC_DIR/prebuilts/kernels/a52sxq/"* "$WORK_DIR/kernel"

if [ ! -s "$WORK_DIR/kernel/boot.img" ]; then
    LOGE "Zine Kernel Optimized boot image not found in the kernel work directory"
    exit 1
fi

if ! grep -a -q '5.4.290-Zine-Kernel-Optimized-@ZineFather-7' "$WORK_DIR/kernel/boot.img"; then
    LOGE "Zine Kernel Optimized release string is missing from boot.img"
    exit 1
fi

if grep -a -q '5.4.290-android11-2-3a78d0f0ea69-rio-a52sxq' "$WORK_DIR/kernel/boot.img"; then
    LOGE "Old Rio release string is still present in boot.img"
    exit 1
fi

LOG_STEP_IN "- Removing incompatible stock kernel modules in vendor"
DELETE_FROM_WORK_DIR "vendor" "lib/modules"
LOG_STEP_OUT

LOG_STEP_IN "- Verifying and patching kernel module vermagic"
bash "$SRC_DIR/scripts/internal/verify_kernel_modules.sh" --patch "$WORK_DIR" || exit 1
LOG_STEP_OUT
