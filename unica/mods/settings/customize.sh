#!/usr/bin/env bash

LOG_STEP_IN "- Setting the Software Information kernel label"
DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk" || exit 1

SEC_SETTINGS_APK="$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk"
if [ ! -d "$SEC_SETTINGS_APK" ]; then
    LOGE "Decoded SecSettings APK not found for kernel-label patch"
    exit 1
fi

python3 - "$SEC_SETTINGS_APK" <<'PY'
import pathlib
import re
import sys

apk_dir = pathlib.Path(sys.argv[1])
method = re.compile(
    r"(?ms)^(?P<header>\.method[^\n]*\bgetFormattedKernelVersion\(\)Ljava/lang/String;[^\n]*\n)"
    r".*?^\.end method(?:\n|$)"
)
label = "ZineKernel Optimised EROFS A52sxq 5.4"
total = 0

for smali in apk_dir.rglob("*.smali"):
    text = smali.read_text(encoding="utf-8")

    def replace_method(match):
        return (
            match.group("header")
            + "    .locals 1\n"
            + f'    const-string v0, "{label}"\n'
            + "    return-object v0\n"
            + ".end method\n"
        )

    updated, count = method.subn(replace_method, text)
    if count:
        smali.write_text(updated, encoding="utf-8")
        total += count

if total == 0:
    raise SystemExit(
        "No getFormattedKernelVersion() method found in decoded SecSettings; refusing to claim the label was changed"
    )
print(f"Patched {total} kernel-version helper method(s) to: {label}")
PY

LOG_STEP_OUT
