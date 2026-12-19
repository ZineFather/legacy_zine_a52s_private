TARGET_FIRMWARE_PATH="$FW_DIR/$(echo -n "$TARGET_FIRMWARE" | sed 's./._.g' | rev | cut -d "_" -f2- | rev)"


# Fix portrait mode
if [[ -f "$TARGET_FIRMWARE_PATH/vendor/lib64/libDualCamBokehCapture.camera.samsung.so" ]]; then
    if grep -q "ro.build.flavor" "$TARGET_FIRMWARE_PATH/vendor/lib64/libDualCamBokehCapture.camera.samsung.so"; then
        SET_PROP "system" "ro.build.flavor" "$(GET_PROP "$TARGET_FIRMWARE_PATH/system/system/build.prop" "ro.build.flavor")"
    elif grep -q "ro.product.name" "$TARGET_FIRMWARE_PATH/vendor/lib64/libDualCamBokehCapture.camera.samsung.so"; then
        sed -i "s/ro.product.name/ro.zinerom.cam_/g" "$WORK_DIR/vendor/lib/libDualCamBokehCapture.camera.samsung.so" && \
            sed -i "s/ro.product.name/ro.zinerom.cam_/g" "$WORK_DIR/vendor/lib/liblivefocus_capture_engine.so" && \
            sed -i "s/ro.product.name/ro.zinerom.cam_/g" "$WORK_DIR/vendor/lib/liblivefocus_preview_engine.so" && \
            sed -i "s/ro.product.name/ro.zinerom.cam_/g" "$WORK_DIR/vendor/lib64/libDualCamBokehCapture.camera.samsung.so" && \
            sed -i "s/ro.product.name/ro.zinerom.cam_/g" "$WORK_DIR/vendor/lib64/liblivefocus_capture_engine.so" && \
            sed -i "s/ro.product.name/ro.zinerom.cam_/g" "$WORK_DIR/vendor/lib64/liblivefocus_preview_engine.so"
        echo -e "\nro.zinerom.cam_ u:object_r:build_prop:s0 exact string" >> "$WORK_DIR/system/system/etc/selinux/plat_property_contexts"
        SET_PROP "system" "ro.zinerom.cam_" "$(GET_PROP "$TARGET_FIRMWARE_PATH/system/system/build.prop" "ro.product.system.name")"
    fi
fi

# Enable/Disable camera cutout protection
if [[ "$SOURCE_SUPPORT_CUTOUT_PROTECTION" != "$TARGET_SUPPORT_CUTOUT_PROTECTION" ]]; then
    if [[ "$TARGET_SINGLE_SYSTEM_IMAGE" == "qssi" ]]; then
        DECODE_APK "system_ext" "priv-app/SystemUI/SystemUI.apk"
        FTP="$APKTOOL_DIR/system_ext/priv-app/SystemUI/SystemUI.apk/res/values/bools.xml"
    elif [[ "$TARGET_SINGLE_SYSTEM_IMAGE" == "essi" ]]; then
        DECODE_APK "product" "overlay/SystemUI__r11sxxx__auto_generated_rro_product.apk"
        FTP="$APKTOOL_DIR/product/overlay/SystemUI__r11sxxx__auto_generated_rro_product.apk/res/values/bools.xml"
    fi

    R="\ \ \ \ <bool name=\"config_enableDisplayCutoutProtection\">$TARGET_SUPPORT_CUTOUT_PROTECTION</bool>"

    sed -i "$(sed -n "/config_enableDisplayCutoutProtection/=" "$FTP") c$R" "$FTP"
fi

# Preserve the original S23 firmware Build Number and add only a ROM identifier.
SOURCE_DISPLAY_ID="$(GET_PROP "$FW_DIR/$SOURCE_FIRMWARE_PATH/system/system/build.prop" "ro.build.display.id")"
if [ -z "$SOURCE_DISPLAY_ID" ]; then
    SOURCE_DISPLAY_ID="$(GET_PROP "system" "ro.build.display.id")"
fi
if [ -z "$SOURCE_DISPLAY_ID" ]; then
    LOGE "Unable to read the original firmware ro.build.display.id"
    exit 1
fi
SET_PROP "system" "ro.build.display.id" "${SOURCE_DISPLAY_ID} | ZineROM"
SET_PROP "system" "ro.zinerom.version" "$ROM_VERSION"
SET_PROP "system" "ro.zinerom.codename" "$ROM_CODENAME"
SET_PROP "system" "ro.zinerom.timestamp" "$ROM_BUILD_TIMESTAMP"
# Experimental native/background blur switches. Keep A73 SurfaceFlinger and
# libgui untouched for ABI safety; unsupported properties are ignored by Android.
SET_PROP "system" "persist.sys.zinerom.nativeblur" "true"
SET_PROP "system" "ro.surface_flinger.supports_background_blur" "true"

# Build integrity hardening. Keep release properties and a certified S23 base.
SET_PROP "system" "ro.build.tags" "release-keys"
SET_PROP "system" "ro.build.type" "user"
SET_PROP "system" "ro.debuggable" "0"
SET_PROP "system" "ro.secure" "1"
SET_PROP "system" "ro.adb.secure" "1"
SET_PROP "system" "ro.oem_unlock_supported" "0"
SET_PROP "system" "persist.sys.zinerom.power_mode" "balanced"

# Crok's RAM Managment Fix
# https://github.com/crok/crokrammgmtfix/blob/master/service.sh#L27-L32
[ -f "$WORK_DIR/system/system/etc/init/ram_mgmt_fix.rc" ] && rm -f "$WORK_DIR/system/system/etc/init/ram_mgmt_fix.rc"
{
    echo "on post-fs-data"
    echo "    exec_background -- /system/bin/cmd device_config set_sync_disabled_for_tests persistent"
    echo "    exec_background -- /system/bin/cmd device_config put activity_manager max_cached_processes 256"
    echo "    exec_background -- /system/bin/cmd device_config put activity_manager max_phantom_processes 2147483647"
    echo "    exec_background -- /system/bin/cmd settings put global settings_enable_monitor_phantom_procs false"
    echo "    exec_background -- /system/bin/cmd device_config put activity_manager max_empty_time_millis 43200000"
    echo "    exec_background -- /system/bin/cmd"
} >> "$WORK_DIR/system/system/etc/init/ram_mgmt_fix.rc"
SET_METADATA "system" "system/etc/init/ram_mgmt_fix.rc" 0 0 644 "u:object_r:system_file:s0"

# ZineROM real CPU power modes, selected from Settings > About ZineROM.
# Values are kHz; writing a large max clamps to the hardware maximum.
{
    echo "# ZineROM power modes (performance / balanced / battery)"
    echo "on property:persist.sys.zinerom.power_mode=performance"
    echo "    write /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq 9999999"
    echo "    write /sys/devices/system/cpu/cpufreq/policy0/scaling_min_freq 1209600"
    echo "    write /sys/devices/system/cpu/cpufreq/policy4/scaling_max_freq 9999999"
    echo "    write /sys/devices/system/cpu/cpufreq/policy4/scaling_min_freq 1804800"
    echo "    write /sys/devices/system/cpu/cpufreq/policy7/scaling_max_freq 9999999"
    echo "    write /sys/devices/system/cpu/cpufreq/policy7/scaling_min_freq 1804800"
    echo "on property:persist.sys.zinerom.power_mode=balanced"
    echo "    write /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq 9999999"
    echo "    write /sys/devices/system/cpu/cpufreq/policy0/scaling_min_freq 0"
    echo "    write /sys/devices/system/cpu/cpufreq/policy4/scaling_max_freq 9999999"
    echo "    write /sys/devices/system/cpu/cpufreq/policy4/scaling_min_freq 0"
    echo "    write /sys/devices/system/cpu/cpufreq/policy7/scaling_max_freq 9999999"
    echo "    write /sys/devices/system/cpu/cpufreq/policy7/scaling_min_freq 0"
    echo "on property:persist.sys.zinerom.power_mode=battery"
    echo "    write /sys/devices/system/cpu/cpufreq/policy0/scaling_min_freq 300000"
    echo "    write /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq 1209600"
    echo "    write /sys/devices/system/cpu/cpufreq/policy4/scaling_min_freq 710400"
    echo "    write /sys/devices/system/cpu/cpufreq/policy4/scaling_max_freq 1612800"
    echo "    write /sys/devices/system/cpu/cpufreq/policy7/scaling_min_freq 710400"
    echo "    write /sys/devices/system/cpu/cpufreq/policy7/scaling_max_freq 1612800"
} > "$WORK_DIR/system/system/etc/init/zinerom_power.rc"
SET_METADATA "system" "system/etc/init/zinerom_power.rc" 0 0 644 "u:object_r:system_file:s0"

LOG_STEP_IN "- Fixing Edge lighting corner radius"
MODEL=$(echo -n "$TARGET_FIRMWARE" | cut -d "/" -f 1)
SET_PROP "system" "ro.factory.model" "$MODEL"
LOG_STEP_OUT
