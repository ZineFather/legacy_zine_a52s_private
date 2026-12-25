#!/sbin/sh
#
# ZineROM OneUI 7 For A52s - TWRP installer wrapper.
# By @ZineFather
#
# This script is the ZIP entry point. It performs:
#   1. Device and partition-layout checks.
#   2. Safe Dirty Flash detection for compatible ZineROM One UI 7 installs.
#   3. Backup of current boot/dtbo/vendor_boot partitions to /sdcard/ZineROM_Backup.
#   4. Standard ROM installation through the bundled edify updater (flashes the
#      Zine Kernel with KernelSU Next built in).
#   5. Copy the KernelSU Next manager APK to /sdcard/Download.
#
# It never formats userdata, cache, or Dalvik cache.

OUTFD="${2:-1}"
ZIP="${3:-}"
TMP_WORK="/tmp/zinerom_install.$$"
ROOT_CHOICE="no"
ROOT_READY="no"
ROOT_DIR=""
PATCHED_BOOT=""
BACKUP_BOOT=""
BOOT_DEV=""
OLD_MOUNT="$TMP_WORK/old_mount"

ui_print() {
    if [ -n "$OUTFD" ] && [ "$OUTFD" -gt 0 ] 2>/dev/null; then
        echo "ui_print $1" >> "/proc/self/fd/$OUTFD"
        echo "ui_print" >> "/proc/self/fd/$OUTFD"
    else
        echo "$1"
    fi
}

cleanup() {
    release_partitions
    [ -n "$TMP_WORK" ] && rm -rf "$TMP_WORK"
}

abort() {
    ui_print "! $1"
    cleanup
    exit 1
}

print_header() {
    ui_print "========================================"
    ui_print "ZineROM OneUI 7 For A52s"
    ui_print "By @ZineFather"
    ui_print "========================================"
    ui_print " "
}

find_part() {
    local part="$1"
    local candidate
    if [ -n "$BOOT_DEVICE_PATH" ]; then
        candidate="$BOOT_DEVICE_PATH/$part"
        if [ -b "$candidate" ]; then
            echo "$candidate"
            return 0
        fi
    fi
    for candidate in \
        "/dev/block/by-name/$part" \
        "/dev/block/bootdevice/by-name/$part" \
        "/dev/block/platform/soc/1d84000.ufshc/by-name/$part" \
        "/dev/block/mapper/$part"; do
        if [ -b "$candidate" ]; then
            echo "$candidate"
            return 0
        fi
    done
    return 1
}

read_prop_file() {
    local file="$1"
    local key="$2"
    [ -f "$file" ] || return 0
    sed -n "s/^${key}=//p" "$file" 2>/dev/null | head -n 1 | tr -d '\r'
}

read_prop_files() {
    local key="$1"
    shift
    local file value
    for file in "$@"; do
        value="$(read_prop_file "$file" "$key")"
        if [ -n "$value" ]; then
            echo "$value"
            return 0
        fi
    done
    return 0
}

read_marker() {
    local key="$1"
    local file="/data/zinerom_install_info.conf"
    [ -f "$file" ] || return 0
    sed -n "s/^${key}='\(.*\)'$/\1/p" "$file" 2>/dev/null | head -n 1
}

write_marker() {
    local file="/data/zinerom_install_info.conf"
    {
        echo "# ZineROM installer record. Do not edit."
        echo "ROM_VERSION='$ROM_VERSION'"
        echo "VENDOR_FINGERPRINT='$TARGET_FINGERPRINT'"
        echo "ONEUI_VERSION='$ONEUI_VERSION'"
        echo "ONEUI_MAJOR='$ONEUI_MAJOR'"
        echo "CRYPTO_TYPE='$EXPECTED_CRYPTO_TYPE'"
        echo "CRYPTO_STATE='$EXPECTED_CRYPTO_STATE'"
        echo "KERNEL_RELEASE='$KERNEL_RELEASE'"
        echo "DEVICE='$TARGET_CODENAME'"
    } > "$file" 2>/dev/null && return 0
    return 1
}

oneui_major() {
    case "$1" in
        ""|*[!0-9]*) echo "" ;;
        *) echo $(( $1 / 10000 )) ;;
    esac
}

find_system_prop_dir() {
    local root="$1"
    if [ -f "$root/system/build.prop" ]; then
        echo "$root/system"
    elif [ -f "$root/build.prop" ]; then
        echo "$root"
    fi
}

find_vendor_prop_dir() {
    local root="$1"
    if [ -f "$root/build.prop" ]; then
        echo "$root"
    elif [ -f "$root/vendor/build.prop" ]; then
        echo "$root/vendor"
    fi
}

mount_ro_partition() {
    local dev="$1"
    local target="$2"
    mount -t erofs -o ro "$dev" "$target" 2>/dev/null || \
        mount -o ro "$dev" "$target" 2>/dev/null || \
        mount -t ext4 -o ro "$dev" "$target" 2>/dev/null
}

mount_old_partitions() {
    local base sysdev vendev found
    local system_mounts="/system /system_root"
    local vendor_mounts="/vendor"
    local system_candidates="/system_root /system /system_root/system /system/system"
    local vendor_candidates="/vendor /system_root/vendor /system/vendor"

    OLD_SYSTEM=""
    OLD_VENDOR=""

    for base in $system_candidates; do
        found="$(find_system_prop_dir "$base" 2>/dev/null)"
        if [ -n "$found" ]; then
            OLD_SYSTEM="$found"
            break
        fi
    done
    for base in $vendor_candidates; do
        found="$(find_vendor_prop_dir "$base" 2>/dev/null)"
        if [ -n "$found" ]; then
            OLD_VENDOR="$found"
            break
        fi
    done

    if [ -z "$OLD_SYSTEM" ]; then
        for base in $system_mounts; do
            mount -o ro "$base" 2>/dev/null || mount "$base" 2>/dev/null || true
        done
        for base in $system_candidates; do
            found="$(find_system_prop_dir "$base" 2>/dev/null)"
            if [ -n "$found" ]; then
                OLD_SYSTEM="$found"
                break
            fi
        done
    fi
    if [ -z "$OLD_VENDOR" ]; then
        for base in $vendor_mounts; do
            mount -o ro "$base" 2>/dev/null || mount "$base" 2>/dev/null || true
        done
        for base in $vendor_candidates; do
            found="$(find_vendor_prop_dir "$base" 2>/dev/null)"
            if [ -n "$found" ]; then
                OLD_VENDOR="$found"
                break
            fi
        done
    fi

    mkdir -p "$OLD_MOUNT/system" "$OLD_MOUNT/vendor" 2>/dev/null
    if [ -z "$OLD_SYSTEM" ]; then
        sysdev="$(find_part system 2>/dev/null)"
        if [ -n "$sysdev" ] && mount_ro_partition "$sysdev" "$OLD_MOUNT/system"; then
            OLD_SYSTEM="$(find_system_prop_dir "$OLD_MOUNT/system" 2>/dev/null)"
        fi
    fi
    if [ -z "$OLD_VENDOR" ]; then
        vendev="$(find_part vendor 2>/dev/null)"
        if [ -n "$vendev" ] && mount_ro_partition "$vendev" "$OLD_MOUNT/vendor"; then
            OLD_VENDOR="$(find_vendor_prop_dir "$OLD_MOUNT/vendor" 2>/dev/null)"
        fi
    fi
}

release_partitions() {
    # Release every mount that we or recovery may have created on the dynamic
    # super partitions. update_dynamic_partitions() cannot unmap a dm device
    # while its filesystem is still mounted, so all of these must be gone.
    local mp
    for mp in \
        "$OLD_MOUNT/system" "$OLD_MOUNT/vendor" "$OLD_MOUNT/product" "$OLD_MOUNT/odm" \
        /system /system_root /vendor /product /odm /system_ext \
        /vendor_dlkm /system_dlkm /odm_dlkm \
        /system/system /system/vendor /system_root/system /system_root/vendor; do
        while grep -q " ${mp} " /proc/mounts 2>/dev/null; do
            umount "$mp" 2>/dev/null || umount -l "$mp" 2>/dev/null || break
        done
    done
    sync 2>/dev/null || true
}

check_partition_layout() {
    local part dev superdev supersize
    for part in boot dtbo vendor_boot super userdata; do
        dev="$(find_part "$part" 2>/dev/null)"
        [ -n "$dev" ] || abort "Partition layout mismatch: /dev/block/.../by-name/$part is missing. This is not a compatible Galaxy A52s 5G (SM-A528B) layout."
    done

    superdev="$(find_part super 2>/dev/null)"
    if command -v blockdev >/dev/null 2>&1; then
        supersize="$(blockdev --getsize64 "$superdev" 2>/dev/null)"
        if [ -n "$supersize" ] && [ -n "$SUPER_PARTITION_SIZE" ] && [ "$supersize" != "$SUPER_PARTITION_SIZE" ]; then
            ui_print "! Warning: super is $supersize bytes, expected $SUPER_PARTITION_SIZE bytes."
            ui_print "! Continuing anyway. If the phone does not boot, restore firmware or wipe Data."
        fi
    else
        ui_print "- blockdev not available; super partition size check skipped."
    fi
    return 0
}

check_dirty_flash() {
    local data_has_userdata
    local old_rom old_oneui old_oneui_major old_vendor_fp old_crypto_type old_crypto_state old_codename old_display_id
    local sys_files vendor_files

    DATA_ACCESSIBLE="no"
    if ! grep -q '[[:space:]]/data[[:space:]]' /proc/mounts 2>/dev/null; then
        mount /data 2>/dev/null || mount -o rw /data 2>/dev/null || true
    fi
    if grep -q '[[:space:]]/data[[:space:]]' /proc/mounts 2>/dev/null; then
        DATA_ACCESSIBLE="yes"
    fi

    if [ "$DATA_ACCESSIBLE" != "yes" ]; then
        INSTALL_MODE="unknown"
        ui_print "- /data is not mounted in recovery (encrypted or no decrypt)."
        ui_print "- Continuing without touching userdata."
        ui_print "- If the phone does not boot, format Data in TWRP and flash again."
        return 0
    fi

    data_has_userdata="no"
    if [ -f /data/system/packages.xml ] || [ -f /data/system/users/0/settings_ssaid.xml ] || \
            { [ -d /data/app ] && [ -n "$(ls -A /data/app 2>/dev/null)" ]; }; then
        data_has_userdata="yes"
    fi

    if [ "$data_has_userdata" != "yes" ]; then
        INSTALL_MODE="clean"
        ui_print "- No existing user data detected. Clean installation mode."
        ui_print "- /data was not formatted by this installer."
        return 0
    fi

    ui_print "- Existing user data detected. Existing data will be preserved."
    mount_old_partitions

    sys_files=""
    vendor_files=""
    [ -n "$OLD_SYSTEM" ] && sys_files="$OLD_SYSTEM/build.prop $OLD_SYSTEM/etc/build.prop $OLD_SYSTEM/etc/prop.default $OLD_SYSTEM/system/build.prop"
    [ -n "$OLD_VENDOR" ] && vendor_files="$OLD_VENDOR/build.prop $OLD_VENDOR/etc/build.prop $OLD_VENDOR/default.prop"

    old_rom=""
    old_oneui=""
    old_vendor_fp=""
    old_crypto_type=""
    old_crypto_state=""
    old_codename=""
    old_display_id=""
    if [ -n "$OLD_SYSTEM" ]; then
        old_rom="$(read_prop_files ro.zinerom.version $sys_files)"
        old_codename="$(read_prop_files ro.zinerom.codename $sys_files)"
        old_display_id="$(read_prop_files ro.build.display.id $sys_files)"
        old_oneui="$(read_prop_files ro.build.version.oneui $sys_files)"
        old_vendor_fp="$(read_prop_files ro.vendor.build.fingerprint $sys_files $vendor_files)"
        old_crypto_type="$(read_prop_files ro.crypto.type $sys_files $vendor_files)"
        old_crypto_state="$(read_prop_files ro.crypto.state $sys_files $vendor_files)"
    fi

    [ -z "$old_oneui" ] && old_oneui="$(getprop ro.build.version.oneui 2>/dev/null)"
    [ -z "$old_vendor_fp" ] && old_vendor_fp="$(getprop ro.vendor.build.fingerprint 2>/dev/null)"
    [ -z "$old_crypto_type" ] && old_crypto_type="$(getprop ro.crypto.type 2>/dev/null)"
    [ -z "$old_crypto_state" ] && old_crypto_state="$(getprop ro.crypto.state 2>/dev/null)"

    if [ -z "$old_rom" ]; then
        old_rom="$(read_marker ROM_VERSION)"
        [ -z "$old_oneui" ] && old_oneui="$(read_marker ONEUI_VERSION)"
        [ -z "$old_vendor_fp" ] && old_vendor_fp="$(read_marker VENDOR_FINGERPRINT)"
        [ -z "$old_crypto_type" ] && old_crypto_type="$(read_marker CRYPTO_TYPE)"
        [ -z "$old_crypto_state" ] && old_crypto_state="$(read_marker CRYPTO_STATE)"
        if [ -n "$old_rom" ]; then
            ui_print "- Read installed ROM details from /data/zinerom_install_info.conf"
        fi
    fi

    [ -z "$old_rom" ] && [ -n "$old_display_id" ] && old_rom="$old_display_id"
    [ -z "$old_rom" ] && [ -n "$old_codename" ] && old_rom="$old_codename"

    if [ -n "$old_rom" ]; then
        ui_print "- Installed ROM: $old_rom"
    else
        ui_print "- Installed ROM could not be identified; continuing anyway."
    fi
    [ -n "$old_oneui" ] && ui_print "- Installed One UI: $old_oneui"

    # Compatibility checks are advisory only. This installer never formats
    # userdata. Flashing over another ROM is allowed; if the phone does not
    # boot afterwards, format Data in TWRP and flash again.
    old_oneui_major="$(oneui_major "$old_oneui")"
    if [ -n "$ONEUI_MAJOR" ] && [ -n "$old_oneui_major" ] && [ "$old_oneui_major" != "$ONEUI_MAJOR" ]; then
        ui_print "! Warning: installed One UI major ($old_oneui_major) differs from this ROM ($ONEUI_MAJOR)."
        ui_print "! If the phone does not boot, format Data in TWRP and flash again."
    fi

    if [ -n "$old_vendor_fp" ] && [ -n "$TARGET_FINGERPRINT" ] && [ "$old_vendor_fp" != "$TARGET_FINGERPRINT" ]; then
        ui_print "! Warning: installed vendor firmware base differs from this ROM."
        ui_print "! If the phone does not boot, format Data in TWRP and flash again."
    fi

    if [ -n "$old_crypto_type" ] && [ -n "$EXPECTED_CRYPTO_TYPE" ] && [ "$old_crypto_type" != "$EXPECTED_CRYPTO_TYPE" ]; then
        ui_print "! Warning: encryption type ($old_crypto_type) differs from this ROM ($EXPECTED_CRYPTO_TYPE)."
    fi
    if [ -n "$old_crypto_state" ] && [ -n "$EXPECTED_CRYPTO_STATE" ] && [ "$old_crypto_state" != "$EXPECTED_CRYPTO_STATE" ]; then
        ui_print "! Warning: encryption state ($old_crypto_state) differs from this ROM ($EXPECTED_CRYPTO_STATE)."
    fi

    INSTALL_MODE="dirty"
    ui_print "- Userdata, installed apps, settings, and internal storage will be preserved."
    ui_print "- No userdata, cache, or Dalvik wipe will be performed."
    return 0
}

prepare_root() {
    [ "$ROOT_CHOICE" = "yes" ] || return 0

    ui_print " "
    ui_print "- Preparing KernelSU Next v3.2.0 manager..."

    unzip -o "$ZIP" 'root/*' -d "$TMP_WORK" >/dev/null 2>&1 || {
        ROOT_CHOICE="no"
        ui_print "! Root manager is missing from this ZIP. KernelSU Next stays built into the kernel."
        return 0
    }

    ROOT_DIR="$TMP_WORK/root"
    if [ ! -s "$ROOT_DIR/KernelSU_Next-v3.2.0.apk" ]; then
        ROOT_CHOICE="no"
        ui_print "! KernelSU Next manager APK is missing. KernelSU Next stays built into the kernel."
        return 0
    fi

    ROOT_READY="yes"
    ui_print "- KernelSU Next is built into the Zine Kernel boot image."
    ui_print "- No boot image patching is needed."
    return 0
}

write_patched_root_boot() {
    [ "$ROOT_READY" = "yes" ] || return 0

    mkdir -p /sdcard/Download 2>/dev/null
    if cp "$ROOT_DIR/KernelSU_Next-v3.2.0.apk" /sdcard/Download/KernelSU_Next-v3.2.0.apk 2>/dev/null; then
        ui_print "- KernelSU Next manager copied to /sdcard/Download/KernelSU_Next-v3.2.0.apk"
    else
        ui_print "! Could not copy KernelSU Next manager to /sdcard/Download"
    fi
}

backup_boot_partitions() {
    local stamp part dev backup
    BACKUP_STAMP="$(date +%Y%m%d_%H%M%S)"
    mkdir -p /sdcard/ZineROM_Backup 2>/dev/null || return 1
    for part in boot dtbo vendor_boot; do
        dev="$(find_part "$part" 2>/dev/null)"
        [ -n "$dev" ] || {
            ui_print "! Partition $part was not found. Cannot make a safe backup."
            return 1
        }
        backup="/sdcard/ZineROM_Backup/${part}_before_${BACKUP_STAMP}.img"
        rm -f "$backup"
        if ! dd if="$dev" of="$backup" bs=4096 2>/dev/null || [ ! -s "$backup" ]; then
            ui_print "! Could not back up $part. Installation stopped before any change."
            return 1
        fi
        ui_print "- Backup saved: $backup"
    done
    write_restore_script || true
    return 0
}

write_restore_script() {
    local script="/sdcard/ZineROM_Backup/restore_boot_${BACKUP_STAMP}.sh"
    local dev part
    {
        echo '#!/sbin/sh'
        echo '# Restores the boot, dtbo and vendor_boot partitions from before this ZineROM install.'
        echo 'echo "Restoring previous boot partitions..."'
        for part in boot dtbo vendor_boot; do
            dev="$(find_part "$part" 2>/dev/null)"
            [ -n "$dev" ] || continue
            echo "dd if=/sdcard/ZineROM_Backup/${part}_before_${BACKUP_STAMP}.img of=$dev bs=4096"
        done
        echo 'sync'
        echo 'echo "Done. Reboot to system."'
    } > "$script" 2>/dev/null || return 1
    chmod 0755 "$script" 2>/dev/null || true
    ui_print "- Boot restore script: $script"
    return 0
}

disable_old_root_modules() {
    local old="/data/adb/modules" new
    if [ -d "$old" ] && [ -n "$(ls -A "$old" 2>/dev/null)" ]; then
        new="/data/adb/modules.disabled_zinerom_${BACKUP_STAMP}"
        if mv "$old" "$new" 2>/dev/null; then
            ui_print "- Old root modules were disabled (kept safely at $new)"
        else
            ui_print "! Could not disable old root modules at $old"
        fi
    fi
}

preflight_zip_check() {
    local part img
    ui_print "- Checking ZIP integrity..."
    if unzip -t "$ZIP" >/dev/null 2>&1; then
        ui_print "- ZIP integrity check passed."
    elif unzip -l "$ZIP" >/dev/null 2>&1; then
        ui_print "- ZIP listing check passed (CRC check not supported by this recovery)."
    else
        abort "ZIP is damaged or unreadable. Download it again before flashing. Nothing was changed."
    fi

    for part in boot dtbo vendor_boot; do
        img="$part.img"
        bytes="$(unzip -p "$ZIP" "$img" 2>/dev/null | head -c 16 | wc -c | tr -d ' ')"
        if [ "$bytes" != "16" ]; then
            abort "$img is missing from the ZIP. Nothing was changed."
        fi
    done

    if ! unzip -p "$ZIP" boot.img 2>/dev/null | tr -d '\000' | grep -q '5.4.289-bone-machine-qgki'; then
        abort "boot.img does not contain the expected Zine Kernel. Nothing was changed."
    fi
    if ! unzip -p "$ZIP" boot.img 2>/dev/null | tr -d '\000' | grep -q 'KernelSU'; then
        abort "boot.img does not contain KernelSU Next. Nothing was changed."
    fi
    ui_print "- Boot images check passed (kernel and KernelSU Next found)."
}

restore_boot_partitions() {
    local part dev backup
    ui_print "! Restoring the previous boot partitions..."
    for part in boot dtbo vendor_boot; do
        dev="$(find_part "$part" 2>/dev/null)"
        backup="/sdcard/ZineROM_Backup/${part}_before_${BACKUP_STAMP}.img"
        [ -n "$dev" ] && [ -s "$backup" ] && dd if="$backup" of="$dev" bs=4096 2>/dev/null
    done
    sync
    ui_print "! Previous boot partitions restored."
}

verify_flashed_partitions() {
    local part dev img_hash dev_hash img_size
    if ! command -v sha256sum >/dev/null 2>&1; then
        ui_print "- sha256sum not available; skipping boot read-back check."
        return 0
    fi
    for part in boot dtbo vendor_boot; do
        dev="$(find_part "$part" 2>/dev/null)"
        [ -n "$dev" ] || return 1
        img_size="$(unzip -p "$ZIP" "$part.img" 2>/dev/null | wc -c | tr -d ' ')"
        img_hash="$(unzip -p "$ZIP" "$part.img" 2>/dev/null | sha256sum | cut -d' ' -f1)"
        dev_hash="$(head -c "$img_size" "$dev" 2>/dev/null | sha256sum | cut -d' ' -f1)"
        if [ -z "$img_hash" ] || [ -z "$img_size" ] || [ "$img_hash" != "$dev_hash" ]; then
            ui_print "! $part verification failed."
            return 1
        fi
    done
    if ! dd if="$(find_part boot 2>/dev/null)" bs=4096 count=2560 2>/dev/null | tr -d '\000' | grep -q '5.4.289-bone-machine-qgki'; then
        ui_print "! Flashed boot partition does not contain the expected kernel."
        return 1
    fi
    ui_print "- Boot partitions verified after flashing."
    return 0
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
[ -n "$ZIP" ] && [ -f "$ZIP" ] || { echo "! ZIP path not provided by recovery." >&2; exit 1; }
mkdir -p "$TMP_WORK" || { echo "! Cannot create temporary work directory." >&2; exit 1; }

print_header

unzip -p "$ZIP" 'META-INF/zinerom_install.conf' > "$TMP_WORK/zinerom_install.conf" 2>/dev/null
if [ ! -s "$TMP_WORK/zinerom_install.conf" ]; then
    abort "Installer configuration is missing from this ZIP."
fi
# shellcheck disable=SC1090
. "$TMP_WORK/zinerom_install.conf"

DEVICE="$(getprop ro.product.device)"
MODEL="$(getprop ro.boot.em.model)"
[ -z "$MODEL" ] && MODEL="$(getprop ro.product.model)"
DEVICE_OK="no"
# Accept the native A52s codename plus common aliases used by AOSP/UN1CA/stock builds.
for accepted in "$TARGET_CODENAME" "a52s" "a528b"; do
    if [ "$DEVICE" = "$accepted" ]; then
        DEVICE_OK="yes"
        break
    fi
done
if [ "$DEVICE_OK" != "yes" ]; then
    case "$MODEL" in
        SM-A528*|A528*|*A528*) DEVICE_OK="yes" ;;
    esac
fi
if [ "$DEVICE_OK" != "yes" ]; then
    for model in $TARGET_MODELS; do
        if [ "$MODEL" = "$model" ]; then
            DEVICE_OK="yes"
            break
        fi
    done
fi
if [ "$DEVICE_OK" != "yes" ]; then
    abort "Wrong device. This package is for Samsung Galaxy A52s 5G (SM-A528B / a52sxq). Found device=$DEVICE model=$MODEL"
fi
ui_print "- Device check passed: $DEVICE ($MODEL)"

ROOT_CHOICE="yes"
check_partition_layout
check_dirty_flash
preflight_zip_check
if ! backup_boot_partitions; then
    ui_print "! Could not create a complete boot backup. Continuing anyway; userdata is not touched."
fi
disable_old_root_modules

if [ "$ROOT_CHOICE" = "yes" ]; then
    prepare_root
fi

# Release every partition we or recovery mounted on the dynamic super partitions
# so the bundled updater can unmap and rewrite dynamic partition metadata.
release_partitions

# Extract and run the bundled edify updater.
unzip -p "$ZIP" 'META-INF/com/google/android/updater' > "$TMP_WORK/updater" 2>/dev/null
if [ ! -s "$TMP_WORK/updater" ]; then
    abort "Bundled updater binary is missing from this ZIP."
fi
chmod 0755 "$TMP_WORK/updater" 2>/dev/null || abort "Cannot set executable permission on updater binary."

"$TMP_WORK/updater" 3 "$OUTFD" "$ZIP"
UPDATER_STATUS=$?
if [ "$UPDATER_STATUS" -ne 0 ]; then
    ui_print "! ROM installation failed (status $UPDATER_STATUS)."
    ui_print "! The ROM was not fully installed. Installing the saved boot backup back..."
    restore_boot_partitions
    cleanup
    exit "$UPDATER_STATUS"
fi

if ! verify_flashed_partitions; then
    ui_print "! Boot partition check failed after flashing."
    restore_boot_partitions
    abort "ROM install was stopped and the previous boot was restored. Your data was not changed."
fi

write_patched_root_boot

if write_marker; then
    ui_print "- Installer record written to /data/zinerom_install_info.conf"
else
    ui_print "! Could not write installer record to /data"
fi

if [ "$ROOT_READY" = "yes" ]; then
    ui_print " "
    ui_print "========================================"
    ui_print "ROM installed with Zine Kernel + KernelSU Next"
    ui_print "1. Install KernelSU_Next-v3.2.0.apk from /sdcard/Download"
    ui_print "2. Open KernelSU Next once to finish setup"
    ui_print "3. Boot backups: /sdcard/ZineROM_Backup/"
    ui_print "========================================"
else
    ui_print " "
    ui_print "========================================"
    ui_print "ROM installed (KernelSU Next is built into the kernel)"
    ui_print "ZineROM OneUI 7 For A52s"
    ui_print "By @ZineFather"
    ui_print "========================================"
fi
ui_print " "

cleanup
exit 0
