LOG "- Rebranding framework hooks for ZineROM"

for APK_TOOL_DIR in \
    "$APKTOOL_DIR/system/framework/framework.jar" \
    "$APKTOOL_DIR/system/framework/knoxsdk.jar"; do
    [ -d "$APK_TOOL_DIR" ] || continue

    while IFS= read -r old_dir; do
        [ -n "$old_dir" ] || continue
        new_dir="${old_dir/io\/mesalabs\/unica/com\/zinerom\/engine}"
        mkdir -p "$(dirname "$new_dir")"
        mv "$old_dir" "$new_dir"
    done < <(find "$APK_TOOL_DIR" -type d -path "*/io/mesalabs/unica")

    find "$APK_TOOL_DIR" -type f -name "*.smali" -exec sed -i \
        -e "s#Lio/mesalabs/unica/#Lcom/zinerom/engine/#g" \
        -e "s#persist.sys.unica.gamehooks#persist.sys.zinerom.gamehooks#g" \
        -e "s#ro.unica.#ro.zinerom.#g" {} +
done
