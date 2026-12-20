# ZineROM merged Wallpaper Resources (all devices) if prepared by the build,
# otherwise fall back to the bundled S21 Wallpaper Resources APK parts.
WALLPAPER_MERGED="$SRC_DIR/unica/mods/wallpaper/wallpaper-res-merged.apk"
WALLPAPER_USE_MERGED=false
if [ -s "$WALLPAPER_MERGED" ] && unzip -tqq "$WALLPAPER_MERGED" > /dev/null 2>&1; then
    if unzip -l "$WALLPAPER_MERGED" 2> /dev/null | grep -q "res/raw/resources_info.json"; then
        WALLPAPER_USE_MERGED=true
    fi
fi

WALLPAPER_TMP="$(mktemp -d)"
WALLPAPER_APK="$WALLPAPER_TMP/wallpaper-res.apk"
if $WALLPAPER_USE_MERGED; then
    LOG "- Using merged ZineROM wallpaper-res APK (all devices)"
    cp "$WALLPAPER_MERGED" "$WALLPAPER_APK"
else
    WALLPAPER_PARTS=("$SRC_DIR/unica/mods/wallpaper"/wallpaper-res.apk.part-*)
    if [ "${#WALLPAPER_PARTS[@]}" -ne 3 ]; then
        LOGE "Expected exactly three S21 wallpaper-res APK parts"
        exit 1
    fi

    LOG "- Merged wallpaper APK not available, using bundled S21 wallpaper-res APK"
    cat "${WALLPAPER_PARTS[@]}" > "$WALLPAPER_APK"
    printf '%s  %s\n' "5ae8697d57ca9637b3fb4095074183fcf99de93706f13d04a386092170b7ffbe" "$WALLPAPER_APK" | sha256sum --check --status || {
        rm -rf "$WALLPAPER_TMP"
        LOGE "S21 Wallpaper Resources APK checksum mismatch"
        exit 1
    }
fi

mkdir -p "$WALLPAPER_TMP/system/priv-app/wallpaper-res"
cp "$WALLPAPER_APK" "$WALLPAPER_TMP/system/priv-app/wallpaper-res/wallpaper-res.apk"
ADD_TO_WORK_DIR "$WALLPAPER_TMP" "system" "priv-app/wallpaper-res/wallpaper-res.apk" \
    0 0 0644 "u:object_r:system_file:s0"
rm -rf "$WALLPAPER_TMP"

# [
RESIZE_APK()
{
    local WEBP_RES="2400"
    local MP4_RES="1080:-1"
    local NULLGLOB_WAS_SET="false"

    shopt -q nullglob && NULLGLOB_WAS_SET="true"
    shopt -s nullglob

    if $TARGET_HAS_QHD_DISPLAY; then
        if [[ "$TARGET_PRODUCT_FIRST_API_LEVEL" -le 30 ]]; then
            WEBP_RES="3200"
        else
            WEBP_RES="3088"
        fi
        MP4_RES="1440:-1"
    fi

    echo "Resize wallpaper-res.apk"
    DECODE_APK "system" "system/priv-app/wallpaper-res/wallpaper-res.apk"

    local WEBP_FILES=("$APKTOOL_DIR/system/priv-app/wallpaper-res/wallpaper-res.apk"/res/drawable-nodpi*/Wallpaper_*.webp)
    for f in "${WEBP_FILES[@]}"; do
        cwebp -q 100 -resize "$WEBP_RES" "$WEBP_RES" "$f" -o "$(dirname "$f")/temp.webp" &> /dev/null
        mv -f "$(dirname "$f")/temp.webp" "$f"
    done

    local MP4_FILES=("$APKTOOL_DIR/system/priv-app/wallpaper-res/wallpaper-res.apk"/res/raw/*.mp4)
    for f in "${MP4_FILES[@]}"; do
        ffmpeg -i "$f" -c:v libx265 -tag:v hvc1 -c:a copy \
            -crf 18 -movflags use_metadata_tags -map_metadata 0 \
            -vf "scale=$MP4_RES,setsar=1:1" -video_track_timescale 60000 \
            "$(dirname "$f")/temp.mp4" &> /dev/null
        mv -f "$(dirname "$f")/temp.webp" "$f"
    done

    if [ "$NULLGLOB_WAS_SET" = "false" ]; then
        shopt -u nullglob
    fi
}
# ]

# The merged APK is already resized/encoded by scripts/internal/build_wallpapers.sh.
! $WALLPAPER_USE_MERGED && RESIZE_APK
