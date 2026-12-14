if [[ "$TARGET_CODENAME" == "a52sxq" ]]; then
    WALLPAPER_URL="https://github.com/ZineFather/legacy_zine_a52s_private/releases/download/zinerom-s21-wallpaper-resource-v1/wallpaper-res.apk"
    WALLPAPER_PATH="$WORK_DIR/system/system/priv-app/wallpaper-res/wallpaper-res.apk"
    rm -f "$WALLPAPER_PATH"
    DOWNLOAD_FILE "$WALLPAPER_URL" "$WALLPAPER_PATH"
    chmod 0644 "$WALLPAPER_PATH"
    LOG "- Installed supplied S21 Wallpaper Resources APK"
fi
