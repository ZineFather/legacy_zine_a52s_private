SKIPUNZIP=1

SET_PROP "system" "ro.unica.version" "$ROM_VERSION"
SET_PROP "system" "ro.unica.codename" "$ROM_CODENAME"
SET_PROP "system" "ro.zinerom.version" "$ROM_VERSION"
ROM_BUILD_NUMBER="${ROM_BUILD_NUMBER:-${ZINEROM_BUILD_NUMBER:-${GITHUB_RUN_NUMBER:-$(date +%Y%m%d)}}}"
SET_PROP "system" "ro.zinerom.build" "$ROM_BUILD_NUMBER"

if $ROM_IS_OFFICIAL; then
    SET_PROP "system" "ro.unica.timestamp" "$ROM_BUILD_TIMESTAMP"

    ADD_TO_WORK_DIR "$SRC_DIR/unica/mods/choidujour" "system" "." 0 0 755 "u:object_r:system_file:s0"

    CERT_NAME="aosp_platform"
    [ -f "$SRC_DIR/security/platform.x509.pem" ] && CERT_NAME="platform"

    rm "$WORK_DIR/system/system/etc/security/otacerts.zip"
    cd "$SRC_DIR" ; zip -q "$WORK_DIR/system/system/etc/security/otacerts.zip" "./security/$CERT_NAME.x509.pem" ; cd - &> /dev/null
else
    echo "Build is not official. Ignoring"
fi
