#!/sbin/sh
#
# ZineROM OneUI 7 For A52s - TWRP installer wrapper.
# By @ZineFather
#
# This script is the ZIP entry point. It performs:
#   1. Device and partition-layout checks.
#   2. Safe Dirty Flash detection for compatible ZineROM One UI 7 installs.
#   3. Volume UP / Volume DOWN optional Magisk root selection.
#   4. Optional root boot-image preparation and verification.
#   5. Standard ROM installation through the bundled edify updater.
#   6. Optional write of the verified patched boot image, with rollback.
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
    if [ -n "$OLD_MOUNT" ] && [ -d "$OLD_MOUNT" ]; then
        umount "$OLD_MOUNT/system" 2>/dev/null
        umount "$OLD_MOUNT/vendor" 2>/dev/null
    fi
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

    # Already mounted by recovery?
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

    # Read-only fallback mount of logical partitions into our temp directory.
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
            abort "Partition layout mismatch: super is $supersize bytes, expected $SUPER_PARTITION_SIZE bytes. Clean installation is required."
        fi
    else
        ui_print "- blockdev not available; super partition size check skipped."
    fi
    return 0
}

check_dirty_flash() {
    local data_mounted data_has_userdata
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
        abort "Data partition is encrypted or not mounted. Decrypt /data in TWRP before installing, or format Data for a clean installation. No data was changed."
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

    ui_print "- Existing user data detected. Checking Dirty Flash compatibility..."
    mount_old_partitions

    sys_files=""
    vendor_files=""
    [ -n "$OLD_SYSTEM" ] && sys_files="$OLD_SYSTEM/build.prop $OLD_SYSTEM/etc/prop.default"
    [ -n "$OLD_VENDOR" ] && vendor_files="$OLD_VENDOR/build.prop $OLD_VENDOR/default.prop"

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

    # Legacy ZineROM builds (V4.2.2 and older) do not set ro.zinerom.version.
    # They identify themselves through ro.build.display.id ("... | ZineROM")
    # and keep ro.zinerom.codename, so accept those as ZineROM too.
    if [ -z "$old_rom" ] && [ -n "$old_display_id" ]; then
        case "$(echo "$old_display_id" | tr '[:upper:]' '[:lower:]')" in
            *zinerom*) old_rom="$old_display_id" ;;
        esac
    fi

    if [ -z "$old_rom" ] && [ -n "$old_codename" ]; then
        case "$(echo "$old_codename" | tr '[:upper:]' '[:lower:]')" in
            *zinerom*) old_rom="ZineROM ($old_codename)" ;;
        esac
    fi

    if [ -z "$old_rom" ]; then
        ui_print "- Installed system: ${OLD_SYSTEM:-not readable}"
        ui_print "- Installed vendor: ${OLD_VENDOR:-not readable}"
        abort "Cannot identify the installed ROM, and existing user data is present. Clean installation required: decrypt or mount /system in TWRP, or wipe Data in TWRP and flash again. This installer did not format anything."
    fi

    ui_print "- Installed ROM: $old_rom"
    case "$(echo "$old_rom" | tr '[:upper:]' '[:lower:]')" in
        *zinerom*) ;;
        *)
            abort "Incompatible installation: installed ROM ($old_rom) is not a compatible ZineROM One UI 7 build. Clean installation required. Wipe Data in TWRP and flash again. No data was erased."
            ;;
    esac

    old_oneui_major="$(oneui_major "$old_oneui")"
    if [ -n "$ONEUI_MAJOR" ] && [ "$old_oneui_major" != "$ONEUI_MAJOR" ]; then
        abort "Incompatible installation: installed One UI base ($old_oneui, major $old_oneui_major) does not match this ROM (major $ONEUI_MAJOR). Clean installation required. Wipe Data in TWRP and flash again. No data was erased."
    fi

    if [ -z "$old_vendor_fp" ]; then
        abort "Incompatible installation: cannot verify the installed firmware/vendor base. Clean installation required, or mount Vendor in TWRP and retry. No data was erased."
    fi
    if [ -n "$TARGET_FINGERPRINT" ] && [ "$old_vendor_fp" != "$TARGET_FINGERPRINT" ]; then
        abort "Incompatible installation: installed vendor firmware base does not match this ROM. Even with the same One UI generation, a different firmware base needs a clean install. Wipe Data in TWRP and flash again. No data was erased."
    fi

    if [ -n "$EXPECTED_CRYPTO_TYPE" ]; then
        if [ -z "$old_crypto_type" ] || [ "$old_crypto_type" != "$EXPECTED_CRYPTO_TYPE" ]; then
            abort "Incompatible installation: encryption type ($old_crypto_type) is not compatible with this ROM ($EXPECTED_CRYPTO_TYPE). Clean installation required. No data was erased."
        fi
    fi
    if [ -n "$EXPECTED_CRYPTO_STATE" ]; then
        if [ -z "$old_crypto_state" ] || [ "$old_crypto_state" != "$EXPECTED_CRYPTO_STATE" ]; then
            abort "Incompatible installation: encryption state ($old_crypto_state) is not compatible with this ROM ($EXPECTED_CRYPTO_STATE). Clean installation required. No data was erased."
        fi
    fi

    INSTALL_MODE="dirty"
    ui_print "- Firmware base matches: $old_vendor_fp"
    ui_print "- Encryption is compatible ($old_crypto_type / $old_crypto_state)"
    ui_print "- Compatible Dirty Flash allowed."
    ui_print "- /data, installed apps, settings, and internal storage will be preserved."
    ui_print "- No userdata, cache, or Dalvik wipe will be performed."
    return 0
}

select_root_choice() {
    local event_log event_pid i key
    event_log="$TMP_WORK/keyevents.log"
    : > "$event_log"

    ui_print "Would you like to install Root?"
    ui_print " "
    ui_print "[Volume UP] Yes — Install Magisk Root"
    ui_print "[Volume DOWN] No — Standard Installation"
    ui_print " "
    ui_print "Waiting up to 15 seconds. Safe default: No Root."
    ui_print " "

    if ! command -v getevent >/dev/null 2>&1; then
        ROOT_CHOICE="no"
        ui_print "- getevent is not available. Using safe default: No Root."
        return 0
    fi

    if command -v stdbuf >/dev/null 2>&1; then
        stdbuf -oL getevent -l > "$event_log" 2>/dev/null &
    else
        getevent -l > "$event_log" 2>/dev/null &
    fi
    event_pid=$!

    key=""
    i=0
    while [ "$i" -lt 15 ]; do
        if grep -qE 'KEY_VOLUMEUP[[:space:]]+DOWN' "$event_log" 2>/dev/null; then
            key="up"
            break
        fi
        if grep -qE 'KEY_VOLUMEDOWN[[:space:]]+DOWN' "$event_log" 2>/dev/null; then
            key="down"
            break
        fi
        sleep 1
        i=$((i + 1))
    done

    kill "$event_pid" 2>/dev/null
    wait "$event_pid" 2>/dev/null

    case "$key" in
        up)
            ROOT_CHOICE="yes"
            ui_print "- Volume UP detected: Magisk root will be installed."
            ;;
        down)
            ROOT_CHOICE="no"
            ui_print "- Volume DOWN detected: Standard installation (no root)."
            ;;
        *)
            ROOT_CHOICE="no"
            ui_print "- No key press detected. Safe default: Standard installation (no root)."
            ;;
    esac
}

prepare_root() {
    local root_assets work_util subshell_status
    [ "$ROOT_CHOICE" = "yes" ] || return 0

    ui_print " "
    ui_print "- Preparing optional Magisk v31.1 root..."
    mkdir -p "$TMP_WORK/magisk_tmp" || { ROOT_CHOICE="no"; ui_print "! Cannot create temporary directory. Continuing without root."; return 0; }

    unzip -o "$ZIP" 'root/*' -d "$TMP_WORK" >/dev/null 2>&1 || {
        ROOT_CHOICE="no"
        ui_print "! Root assets are missing from this ZIP. Continuing without root."
        return 0
    }

    chmod -R 755 "$TMP_WORK/root/assets" 2>/dev/null
    ROOT_DIR="$TMP_WORK/root"
    root_assets="$ROOT_DIR/assets"
    if [ ! -s "$ROOT_DIR/Magisk-v31.1.apk" ] || [ ! -f "$root_assets/boot_patch.sh" ] || \
            [ ! -s "$root_assets/util_functions.sh" ] || [ ! -x "$root_assets/magiskboot" ] || \
            [ ! -x "$root_assets/magisk" ] || [ ! -x "$root_assets/magiskinit" ] || \
            [ ! -s "$root_assets/init-ld" ]; then
        ROOT_CHOICE="no"
        ui_print "! Root assets are incomplete. Continuing without root."
        return 0
    fi

    unzip -p "$ZIP" 'boot.img' > "$ROOT_DIR/boot.img" 2>/dev/null || {
        ROOT_CHOICE="no"
        ui_print "! boot.img is missing from this ZIP. Continuing without root."
        return 0
    }
    if [ ! -s "$ROOT_DIR/boot.img" ]; then
        ROOT_CHOICE="no"
        ui_print "! boot.img is empty. Continuing without root."
        return 0
    fi

    if ! grep -a -q "$KERNEL_RELEASE" "$ROOT_DIR/boot.img"; then
        ROOT_CHOICE="no"
        ui_print "! Zine Kernel release string is missing from boot.img. Continuing without root."
        return 0
    fi
    if grep -a -q '5.4.290-android11-2-3a78d0f0ea69-rio-a52sxq' "$ROOT_DIR/boot.img"; then
        ROOT_CHOICE="no"
        ui_print "! Old Rio kernel release string found in boot.img. Continuing without root."
        return 0
    fi

    mkdir -p "/sdcard/ZineROM_Root_Backup" 2>/dev/null || {
        ROOT_CHOICE="no"
        ui_print "! Cannot create /sdcard/ZineROM_Root_Backup. Continuing without root to keep a recovery path."
        return 0
    }
    BACKUP_BOOT="/sdcard/ZineROM_Root_Backup/boot_stock_$(date +%Y%m%d_%H%M%S).img"
    if ! cp "$ROOT_DIR/boot.img" "$BACKUP_BOOT" 2>/dev/null || \
            ! cp "$ROOT_DIR/boot.img" "/sdcard/ZineROM_Root_Backup/boot_stock.img" 2>/dev/null; then
        ROOT_CHOICE="no"
        ui_print "! Failed to back up the unrooted boot image. Continuing without root."
        return 0
    fi
    ui_print "- Unrooted boot backup: $BACKUP_BOOT"
    ui_print "- Fixed restore image: /sdcard/ZineROM_Root_Backup/boot_stock.img"

    work_util="$root_assets/util_functions.work.sh"
    sed "s|^TMPDIR=/dev/tmp\$|TMPDIR=$TMP_WORK/magisk_tmp|" "$root_assets/util_functions.sh" > "$work_util" || {
        ROOT_CHOICE="no"
        ui_print "! Cannot prepare Magisk utilities. Continuing without root."
        return 0
    }

    (
        cd "$root_assets" || exit 1
        BOOTMODE=false
        OUTFD="$OUTFD"
        KEEPVERITY=true
        KEEPFORCEENCRYPT=true
        PATCHVBMETAFLAG=false
        RECOVERYMODE=false
        LEGACYSAR=false
        . ./util_functions.work.sh
        ui_print() {
            if [ -n "$OUTFD" ] && [ "$OUTFD" -gt 0 ] 2>/dev/null; then
                echo "ui_print $1" >> "/proc/self/fd/$OUTFD"
                echo "ui_print" >> "/proc/self/fd/$OUTFD"
            else
                echo "$1"
            fi
        }
        abort() {
            ui_print "! $1"
            exit 1
        }
        set -- "$ROOT_DIR/boot.img"
        SOURCEDMODE=1
        . ./boot_patch.sh
    )
    subshell_status=$?
    if [ "$subshell_status" -ne 0 ] || [ ! -s "$root_assets/new-boot.img" ]; then
        ROOT_CHOICE="no"
        ui_print "! Magisk boot patch failed. Continuing with standard unrooted installation."
        return 0
    fi

    mkdir -p "$ROOT_DIR/verify" || { ROOT_CHOICE="no"; ui_print "! Cannot verify patched boot image. Continuing without root."; return 0; }
    cp "$root_assets/new-boot.img" "$ROOT_DIR/verify/new-boot.img" || { ROOT_CHOICE="no"; ui_print "! Cannot verify patched boot image. Continuing without root."; return 0; }
    if ! ( cd "$ROOT_DIR/verify" && "$root_assets/magiskboot" unpack new-boot.img >/dev/null 2>&1 ); then
        ROOT_CHOICE="no"
        ui_print "! Patched boot image failed to unpack. Continuing without root."
        return 0
    fi
    if ! "$root_assets/magiskboot" cpio "$ROOT_DIR/verify/ramdisk.cpio" 'exists .backup/.magisk' >/dev/null 2>&1; then
        ROOT_CHOICE="no"
        ui_print "! Magisk ramdisk backup is missing from patched boot image. Continuing without root."
        return 0
    fi
    if [ ! -f "$ROOT_DIR/verify/kernel" ] || \
            ! grep -a -q "$KERNEL_RELEASE" "$ROOT_DIR/verify/kernel" || \
            ! grep -a -q "$KERNEL_VERMAGIC" "$ROOT_DIR/verify/kernel"; then
        ROOT_CHOICE="no"
        ui_print "! Patched kernel release or vermagic check failed. Continuing without root."
        return 0
    fi

    PATCHED_BOOT="$ROOT_DIR/patched_boot.img"
    cp "$root_assets/new-boot.img" "$PATCHED_BOOT" || { ROOT_CHOICE="no"; ui_print "! Cannot save patched boot image. Continuing without root."; return 0; }
    ROOT_READY="yes"
    ui_print "- Patched boot image verified: Magisk ramdisk, Zine Kernel Optimized release, and vermagic intact."
    ui_print "- Root will be written only after the ROM installation succeeds."
    return 0
}

write_patched_root_boot() {
    local device model
    [ "$ROOT_READY" = "yes" ] || return 0

    device="$(getprop ro.product.device)"
    model="$(getprop ro.boot.em.model)"
    [ -z "$model" ] && model="$(getprop ro.product.model)"
    case "$device" in
        "$TARGET_CODENAME") ;;
        *)
            case " $TARGET_MODELS " in
                *" $model "*) ;;
                *) ROOT_READY="no"; ui_print "! Device changed before root write. Skipping root boot write."; return 0 ;;
            esac
            ;;
    esac

    BOOT_DEV="$(find_part boot 2>/dev/null)"
    if [ -z "$BOOT_DEV" ]; then
        ROOT_READY="no"
        ui_print "! Boot partition not found. Root was not written; ROM boot image remains unrooted."
        return 0
    fi
    case "$BOOT_DEV" in
        */boot) ;;
        *) ROOT_READY="no"; ui_print "! Unexpected boot partition path ($BOOT_DEV). Refusing to write root."; return 0 ;;
    esac

    ui_print "- Writing verified rooted boot image to $BOOT_DEV..."
    if ! dd if="$PATCHED_BOOT" of="$BOOT_DEV" bs=4096 2>/dev/null; then
        ROOT_READY="no"
        ui_print "! Writing rooted boot image failed. Restoring unrooted ROM boot image..."
        if dd if="$ROOT_DIR/boot.img" of="$BOOT_DEV" bs=4096 2>/dev/null; then
            sync
            ui_print "- Unrooted ROM boot image restored. The ROM remains bootable without root."
        else
            ui_print "! Automatic boot restore failed. Restore /sdcard/ZineROM_Root_Backup/boot_stock.img in TWRP (Install Image > Boot)."
        fi
        return 0
    fi
    sync
    ui_print "- Root installed. Zine Kernel Optimized is preserved."

    mkdir -p /sdcard/Download 2>/dev/null
    if cp "$ROOT_DIR/Magisk-v31.1.apk" /sdcard/Download/Magisk-v31.1.apk 2>/dev/null; then
        ui_print "- Magisk app copied to /sdcard/Download/Magisk-v31.1.apk"
    else
        ui_print "! Could not copy Magisk app to /sdcard/Download"
    fi
    ui_print "- Restore path: /sdcard/ZineROM_Root_Backup/boot_stock.img"
    ui_print "  or flash ZineROM_A52s_Root_Restore.zip in TWRP."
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
if [ "$DEVICE" = "$TARGET_CODENAME" ]; then
    DEVICE_OK="yes"
else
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

select_root_choice
check_partition_layout
check_dirty_flash

if [ "$ROOT_CHOICE" = "yes" ]; then
    prepare_root
fi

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
    if [ "$ROOT_READY" = "yes" ]; then
        ui_print "! Root boot image was not written. The installed ROM boot image is unrooted and bootable."
    fi
    cleanup
    exit "$UPDATER_STATUS"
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
    ui_print "ROM installed with optional Magisk root"
    ui_print "1. Install Magisk-v31.1.apk from /sdcard/Download"
    ui_print "2. Open Magisk once to finish setup"
    ui_print "3. Restore: /sdcard/ZineROM_Root_Backup/boot_stock.img"
    ui_print "   or flash ZineROM_A52s_Root_Restore.zip"
    ui_print "========================================"
else
    ui_print " "
    ui_print "========================================"
    ui_print "ROM installed without root"
    ui_print "ZineROM OneUI 7 For A52s"
    ui_print "By @ZineFather"
    ui_print "========================================"
fi
ui_print " "

cleanup
exit 0
