rm -f "$WORK_DIR/kernel/"*.img

LOG "- Replacing kernel binaries with Rio (Vanilla)"
cp -fa "$SRC_DIR/prebuilts/kernels/a52sxq/"* "$WORK_DIR/kernel"

LOG_STEP_IN "- Pre-rooting the existing Rio boot image with official Magisk v31.1"
MAGISK_TMP="$(mktemp -d)"
MAGISK_APK="$MAGISK_TMP/Magisk-v31.1.apk"
curl --fail --location --silent --show-error --retry 5 --retry-all-errors \
    --retry-delay 5 --connect-timeout 30 --max-time 300 \
    "https://github.com/topjohnwu/Magisk/releases/download/v31.1/Magisk-v31.1.apk" \
    --output "$MAGISK_APK"
printf '%s  %s\n' "89cefac0a318afa39fb3880c45c87b036c05bc1ebf02a7a715b7f8d7c26ac6e7" "$MAGISK_APK" | sha256sum --check --status || {
    LOGE "Official Magisk v31.1 checksum mismatch"
    exit 1
}

unzip -p "$MAGISK_APK" assets/boot_patch.sh > "$MAGISK_TMP/boot_patch.sh"
unzip -p "$MAGISK_APK" assets/util_functions.sh > "$MAGISK_TMP/util_functions.sh"
unzip -p "$MAGISK_APK" lib/x86_64/libmagiskboot.so > "$MAGISK_TMP/magiskboot"
unzip -p "$MAGISK_APK" lib/arm64-v8a/libmagisk.so > "$MAGISK_TMP/magisk"
unzip -p "$MAGISK_APK" lib/arm64-v8a/libmagiskinit.so > "$MAGISK_TMP/magiskinit"
unzip -p "$MAGISK_APK" lib/arm64-v8a/libinit-ld.so > "$MAGISK_TMP/init-ld"
chmod 0755 "$MAGISK_TMP/boot_patch.sh" "$MAGISK_TMP/magiskboot" \
    "$MAGISK_TMP/magisk" "$MAGISK_TMP/magiskinit" "$MAGISK_TMP/init-ld"
for MAGISK_ASSET in boot_patch.sh util_functions.sh magiskboot magisk magiskinit init-ld; do
    if [ ! -s "$MAGISK_TMP/$MAGISK_ASSET" ]; then
        LOGE "Missing Magisk patcher asset: $MAGISK_ASSET"
        exit 1
    fi
done

if [ ! -s "$WORK_DIR/kernel/boot.img" ]; then
    LOGE "Rio boot image not found in the kernel work directory"
    exit 1
fi
(
    cd "$MAGISK_TMP"
    BOOTMODE=false
    OUTFD=1
    KEEPVERITY=true
    KEEPFORCEENCRYPT=true
    PATCHVBMETAFLAG=false
    RECOVERYMODE=false
    LEGACYSAR=false
    . ./util_functions.sh
    ui_print() { printf '%s\n' "$1"; }
    abort() { ui_print "$1" >&2; exit 1; }
    SOURCEDMODE=1
    . ./boot_patch.sh "$WORK_DIR/kernel/boot.img"
)
if [ ! -s "$MAGISK_TMP/new-boot.img" ]; then
    LOGE "Magisk did not produce a patched Rio boot image"
    exit 1
fi

mkdir -p "$MAGISK_TMP/original" "$MAGISK_TMP/patched"
cp "$WORK_DIR/kernel/boot.img" "$MAGISK_TMP/original/boot.img"
cp "$MAGISK_TMP/new-boot.img" "$MAGISK_TMP/patched/boot.img"
(cd "$MAGISK_TMP/original" && "$MAGISK_TMP/magiskboot" unpack boot.img >/dev/null)
(cd "$MAGISK_TMP/patched" && "$MAGISK_TMP/magiskboot" unpack boot.img >/dev/null)
if ! cmp -s "$MAGISK_TMP/original/kernel" "$MAGISK_TMP/patched/kernel"; then
    LOGE "Magisk unexpectedly modified the existing Rio kernel payload"
    exit 1
fi
if "$MAGISK_TMP/magiskboot" cpio "$MAGISK_TMP/patched/ramdisk.cpio" test; then
    LOGE "Magisk did not patch the Rio ramdisk"
    exit 1
else
    MAGISK_CPIO_STATUS=$?
    if [ "$MAGISK_CPIO_STATUS" -ne 1 ]; then
        LOGE "Magisk ramdisk verification failed with status $MAGISK_CPIO_STATUS"
        exit 1
    fi
fi
"$MAGISK_TMP/magiskboot" cpio "$MAGISK_TMP/patched/ramdisk.cpio" \
    "extract .backup/.magisk $MAGISK_TMP/magisk-config" >/dev/null
chmod 0644 "$MAGISK_TMP/magisk-config"
grep -Fxq 'KEEPVERITY=true' "$MAGISK_TMP/magisk-config"
grep -Fxq 'KEEPFORCEENCRYPT=true' "$MAGISK_TMP/magisk-config"
"$MAGISK_TMP/magiskboot" cpio "$MAGISK_TMP/patched/ramdisk.cpio" \
    'exists overlay.d/sbin/magisk.xz' >/dev/null
cp -f "$MAGISK_TMP/new-boot.img" "$WORK_DIR/kernel/boot.img"

mkdir -p "$MAGISK_TMP/system/app/Magisk"
cp "$MAGISK_APK" "$MAGISK_TMP/system/app/Magisk/Magisk.apk"
ADD_TO_WORK_DIR "$MAGISK_TMP" "system" "app/Magisk/Magisk.apk" 0 0 0644 "u:object_r:system_file:s0"
rm -rf "$MAGISK_TMP"
LOG_STEP_OUT

LOG_STEP_IN "- Removing kernel modules in vendor"
DELETE_FROM_WORK_DIR "vendor" "lib/modules"
LOG_STEP_OUT
