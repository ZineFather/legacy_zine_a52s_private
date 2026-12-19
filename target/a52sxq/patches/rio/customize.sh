rm -f "$WORK_DIR/kernel/"*.img

LOG "- Replacing kernel binaries with Zine Kernel (KernelSU Next built-in)"
cp -fa "$SRC_DIR/prebuilts/kernels/a52sxq/"* "$WORK_DIR/kernel"

for img in boot.img dtbo.img vendor_boot.img; do
    if [ ! -s "$WORK_DIR/kernel/$img" ]; then
        LOGE "Kernel image $img not found in the kernel work directory"
        exit 1
    fi
done

if ! grep -a -q '5.4.289-bone-machine-qgki' "$WORK_DIR/kernel/boot.img"; then
    LOGE "KernelSU Next kernel release string is missing from boot.img"
    exit 1
fi

if ! grep -a -q 'KernelSU' "$WORK_DIR/kernel/boot.img"; then
    LOGE "KernelSU Next code is missing from boot.img"
    exit 1
fi

LOG_STEP_IN "- Removing incompatible stock kernel modules in vendor"
DELETE_FROM_WORK_DIR "vendor" "lib/modules"
LOG_STEP_OUT
