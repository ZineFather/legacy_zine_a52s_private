TARGET_FIRMWARE_PATH="$FW_DIR/$(echo -n "$TARGET_FIRMWARE" | sed 's./._.g' | rev | cut -d "_" -f2- | rev)"


# Fix portrait mode
if [[ -f "$TARGET_FIRMWARE_PATH/vendor/lib64/libDualCamBokehCapture.camera.samsung.so" ]]; then
    if grep -q "ro.build.flavor" "$TARGET_FIRMWARE_PATH/vendor/lib64/libDualCamBokehCapture.camera.samsung.so"; then
        SET_PROP "system" "ro.build.flavor" "$(GET_PROP "$TARGET_FIRMWARE_PATH/system/system/build.prop" "ro.build.flavor")"
    elif grep -q "ro.product.name" "$TARGET_FIRMWARE_PATH/vendor/lib64/libDualCamBokehCapture.camera.samsung.so"; then
        sed -i "s/ro.product.name/ro.unica.camera/g" "$WORK_DIR/vendor/lib/libDualCamBokehCapture.camera.samsung.so" && \
            sed -i "s/ro.product.name/ro.unica.camera/g" "$WORK_DIR/vendor/lib/liblivefocus_capture_engine.so" && \
            sed -i "s/ro.product.name/ro.unica.camera/g" "$WORK_DIR/vendor/lib/liblivefocus_preview_engine.so" && \
            sed -i "s/ro.product.name/ro.unica.camera/g" "$WORK_DIR/vendor/lib64/libDualCamBokehCapture.camera.samsung.so" && \
            sed -i "s/ro.product.name/ro.unica.camera/g" "$WORK_DIR/vendor/lib64/liblivefocus_capture_engine.so" && \
            sed -i "s/ro.product.name/ro.unica.camera/g" "$WORK_DIR/vendor/lib64/liblivefocus_preview_engine.so"
        echo -e "\nro.unica.camera u:object_r:build_prop:s0 exact string" >> "$WORK_DIR/system/system/etc/selinux/plat_property_contexts"
        SET_PROP "system" "ro.unica.camera" "$(GET_PROP "$TARGET_FIRMWARE_PATH/system/system/build.prop" "ro.product.system.name")"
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

# Preserve the donor firmware display ID and append one short ROM identifier.
STOCK_DISPLAY_ID="$(GET_PROP "system" "ro.build.display.id")"
[ -z "$STOCK_DISPLAY_ID" ] && STOCK_DISPLAY_ID="$ROM_VERSION"
CUSTOM_PROP="${STOCK_DISPLAY_ID} | ZineROM"
SET_PROP "system" "ro.build.display.id" "$CUSTOM_PROP"
# Descriptive metadata for ROM tools and Settings integrations; Rio kernel binary is unchanged.
SET_PROP "system" "ro.unica.kernel.name" "Zine Kernel Optimized a52sxq"
SET_PROP "system" "ro.unica.kernel.version" "5.4"
# Experimental native/background blur switches. Keep A73 SurfaceFlinger and
# libgui untouched for ABI safety; unsupported properties are ignored by Android.
SET_PROP "system" "persist.sys.unica.nativeblur" "true"
SET_PROP "system" "ro.surface_flinger.supports_background_blur" "true"

# Crok's RAM Managment Fix
# https://github.com/crok/crokrammgmtfix/blob/master/service.sh#L27-L32
[ -f "$WORK_DIR/system/system/etc/init/ram_mgmt_fix.rc" ] && rm -f "$WORK_DIR/system/system/etc/init/ram_mgmt_fix.rc"
{
    echo "on post-fs-data"
    echo "    exec_background -- /system/bin/cmd device_config set_sync_disabled_for_tests persistent"
    echo "    exec_background -- /system/bin/cmd device_config put activity_manager max_cached_processes 128"
    echo "    exec_background -- /system/bin/cmd device_config put activity_manager max_phantom_processes 32"
    echo "    exec_background -- /system/bin/cmd settings put global settings_enable_monitor_phantom_procs false"
    echo "    exec_background -- /system/bin/cmd device_config put activity_manager max_empty_time_millis 21600000"
    echo "    exec_background -- /system/bin/cmd"
    echo "on boot"
    echo "    exec_background -- /system/bin/cmd settings put global adaptive_battery_management_enabled 1"
    echo "    exec_background -- /system/bin/cmd settings put global app_standby_enabled 1"
} >> "$WORK_DIR/system/system/etc/init/ram_mgmt_fix.rc"
SET_METADATA "system" "system/etc/init/ram_mgmt_fix.rc" 0 0 644 "u:object_r:system_file:s0"

LOG_STEP_IN "- Fixing Edge lighting corner radius"
MODEL=$(echo -n "$TARGET_FIRMWARE" | cut -d "/" -f 1)
SET_PROP "system" "ro.factory.model" "$MODEL"
LOG_STEP_OUT
