#!/usr/bin/env bash

LOG_STEP_IN "- Adding ZineROM Settings and About page"
DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk" || exit 1

SEC_SETTINGS_APK="$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk"
if [ ! -d "$SEC_SETTINGS_APK" ]; then
    LOGE "Decoded SecSettings APK not found"
    exit 1
fi

python3 - "$SEC_SETTINGS_APK" "$MODPATH" <<'PY'
import pathlib
import re
import shutil
import sys

apk = pathlib.Path(sys.argv[1])
mod = pathlib.Path(sys.argv[2]) / "SecSettings.apk"

if not mod.is_dir():
    raise SystemExit(f"ZineROM Settings overlay not found: {mod}")

# Add new resources and smali without replacing any original Samsung file.
new_files = [
    "res/drawable-nodpi/zinerom_logo.png",
    "res/drawable-nodpi/zinerom_hero_banner.png",
    "res/drawable-nodpi/zinerom_landscape_bg.png",
    "res/layout/zinerom_settings_header.xml",
    "res/layout/zinerom_about_header.xml",
    "res/xml/zinerom_about_settings.xml",
    "res/xml/zinerom_ota_settings.xml",
    "smali_classes3/com/zinerom/settings/ZineRomAboutFragment.smali",
]
ota_smali = sorted((mod / "smali_classes3/com/zinerom/settings").glob("ZineRomOtaFragment*.smali"))
if not ota_smali:
    raise SystemExit("Missing ZineROM OTA fragment smali files")
for f in ota_smali:
    new_files.append(str(f.relative_to(mod)))
for rel in new_files:
    src = mod / rel
    if not src.is_file():
        raise SystemExit(f"Missing ZineROM Settings overlay file: {rel}")
    dst = apk / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)
    print(f"Added {rel}")

# Assemble the main OTA fragment smali from its committed parts.
ota_dir = mod / "smali_classes3/com/zinerom/settings"
main_smali = apk / "smali_classes3/com/zinerom/settings/ZineRomOtaFragment.smali"
if not main_smali.is_file():
    parts = sorted(ota_dir.glob("ZineRomOtaFragment.smali.part*"))
    if not parts:
        raise SystemExit("Missing ZineROM OTA fragment smali parts")
    main_smali.parent.mkdir(parents=True, exist_ok=True)
    with main_smali.open("wb") as out:
        for part in parts:
            out.write(part.read_bytes())
    print(f"Assembled {main_smali.relative_to(apk)} from {len(parts)} parts")

# Merge EN/AR strings into the decoded SecSettings resources.
def merge_strings(src_xml, dst_xml):
    text = src_xml.read_text(encoding="utf-8")
    full_blocks = re.findall(r'(<string\s+name="([^"]+)"[^>]*>.*?</string>)', text, re.S)
    if not full_blocks:
        raise SystemExit(f"No string blocks found in {src_xml}")
    if dst_xml.is_file():
        dst_text = dst_xml.read_text(encoding="utf-8")
    else:
        dst_text = '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n</resources>\n'
    for block, name in full_blocks:
        dst_text = re.sub(
            r'<string\s+name="' + re.escape(name) + r'"[^>]*>.*?</string>\s*',
            "",
            dst_text,
            flags=re.S,
        )
    insertion = "\n".join("    " + block for block, _ in full_blocks) + "\n"
    if "</resources>" not in dst_text:
        raise SystemExit(f"Malformed resources file: {dst_xml}")
    dst_text = dst_text.replace("</resources>", insertion + "</resources>", 1)
    dst_xml.parent.mkdir(parents=True, exist_ok=True)
    dst_xml.write_text(dst_text, encoding="utf-8")
    print(f"Merged {len(full_blocks)} strings into {dst_xml.relative_to(apk)}")

merge_strings(mod / "res/values/strings.xml", apk / "res/values/strings.xml")
merge_strings(mod / "res/values-ar/strings.xml", apk / "res/values-ar/strings.xml")

# Insert the ZineROM hero banner at the top of the main Settings homepage.
xml_dir = apk / "res/xml"
candidates = []
for xml in sorted(xml_dir.glob("*.xml")):
    text = xml.read_text(encoding="utf-8", errors="replace")
    if "TopLevelSettings" in text or "top_level" in text:
        candidates.append(xml)
preferred = xml_dir / "sec_top_level_settings.xml"
if preferred.is_file():
    top_xml = preferred
elif candidates:
    top_xml = candidates[0]
else:
    raise SystemExit(
        "Could not find the Samsung Settings top-level preference XML; "
        "refusing to build without the ZineROM homepage banner"
    )

top_text = top_xml.read_text(encoding="utf-8")
if "zinerom_about" not in top_text:
    banner = (
        '    <com.android.settingslib.widget.LayoutPreference\n'
        '        android:key="zinerom_about"\n'
        '        android:layout="@layout/zinerom_settings_header"\n'
        '        android:title="@string/zinerom_about_title"\n'
        '        android:summary="@string/zinerom_about_summary"\n'
        '        android:fragment="com.zinerom.settings.ZineRomAboutFragment"\n'
        '        android:selectable="true"\n'
        '        android:order="-10000" />\n'
    )
    match = re.search(r'<PreferenceScreen\b[^>]*>', top_text, re.S)
    if not match:
        raise SystemExit(f"No PreferenceScreen root in {top_xml.name}")
    top_text = top_text[:match.end()] + "\n" + banner + top_text[match.end():]
    top_xml.write_text(top_text, encoding="utf-8")
    print(f"Inserted ZineROM homepage banner into {top_xml.relative_to(apk)}")
else:
    print(f"ZineROM homepage banner already present in {top_xml.relative_to(apk)}")

# Add the Software Updates entry to the main Settings homepage.
if "zinerom_ota_home" not in top_text:
    ota_entry = (
        '    <Preference\n'
        '        android:key="zinerom_ota_home"\n'
        '        android:title="@string/zinerom_ota_title"\n'
        '        android:summary="@string/zinerom_ota_summary"\n'
        '        android:fragment="com.zinerom.settings.ZineRomOtaFragment"\n'
        '        android:selectable="true"\n'
        '        android:order="-9999" />\n'
    )
    match = re.search(r'<PreferenceScreen\b[^>]*>', top_text, re.S)
    if not match:
        raise SystemExit(f"No PreferenceScreen root in {top_xml.name}")
    top_text = top_text[:match.end()] + "\n" + ota_entry + top_text[match.end():]
    top_xml.write_text(top_text, encoding="utf-8")
    print(f"Inserted ZineROM Software Updates entry into {top_xml.relative_to(apk)}")
else:
    print(f"ZineROM Software Updates entry already present in {top_xml.relative_to(apk)}")

# Make sure the Settings app can reach the OTA manifest over HTTPS.
manifest_xml = apk / "AndroidManifest.xml"
if manifest_xml.is_file():
    manifest_text = manifest_xml.read_text(encoding="utf-8")
    if "android.permission.INTERNET" not in manifest_text:
        if "<application" not in manifest_text:
            raise SystemExit("Malformed AndroidManifest.xml: no <application> tag")
        manifest_text = manifest_text.replace(
            "<application",
            '    <uses-permission android:name="android.permission.INTERNET" />\n\n    <application',
            1,
        )
        manifest_xml.write_text(manifest_text, encoding="utf-8")
        print("Added INTERNET permission to SecSettings AndroidManifest.xml")

# Load the project link configuration and verify that the About page uses it.
links = {}
links_conf = mod.parent / "zinerom_links.conf"
if links_conf.is_file():
    for line in links_conf.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            key, value = line.split("=", 1)
            links[key.strip()] = value.strip()
if not links:
    raise SystemExit("ZineROM link configuration missing or empty: zinerom_links.conf")

en_text = (apk / "res/values/strings.xml").read_text(encoding="utf-8")
ar_text = (apk / "res/values-ar/strings.xml").read_text(encoding="utf-8")
about_text = (apk / "res/xml/zinerom_about_settings.xml").read_text(encoding="utf-8")
smali_text = (apk / "smali_classes3/com/zinerom/settings/ZineRomAboutFragment.smali").read_text(encoding="utf-8")

checks = {
    "banner preference": "zinerom_about" in top_xml.read_text(encoding="utf-8"),
    "about page XML": (apk / "res/xml/zinerom_about_settings.xml").is_file(),
    "about fragment": (apk / "smali_classes3/com/zinerom/settings/ZineRomAboutFragment.smali").is_file(),
    "English strings": "About ZineROM" in en_text,
    "Arabic strings": "حول ZineROM" in ar_text,
    "Arabic support group": "مجموعة الدعم" in ar_text,
    "Arabic telegram channel": "قناة تيليجرام" in ar_text,
    "Arabic report bug": "الإبلاغ عن مشكلة" in ar_text,
    "Arabic kernel info": "معلومات الكيرنل" in ar_text,
    "Arabic developer": "المطور" in ar_text,
    "support group entry": "zinerom_support_group" in about_text,
    "telegram group entry": "zinerom_telegram_group" in about_text,
    "updates channel entry": "zinerom_updates_channel" in about_text,
    "support group URL": links.get("SUPPORT_GROUP_URL", "") in en_text,
    "telegram group URL": links.get("TELEGRAM_GROUP_URL", "") in en_text,
    "updates channel URL": links.get("UPDATES_CHANNEL_URL", "") in en_text,
    "report bug URL": links.get("REPORT_BUG_URL", "") in en_text,
    "no old Telegram link": ("custom" + "romguy") not in en_text and ("custom" + "romguy") not in ar_text and ("custom" + "romguy") not in smali_text,
    "OTA homepage entry": "zinerom_ota_home" in top_xml.read_text(encoding="utf-8"),
    "OTA settings XML": (apk / "res/xml/zinerom_ota_settings.xml").is_file(),
    "OTA fragment": (apk / "smali_classes3/com/zinerom/settings/ZineRomOtaFragment.smali").is_file(),
    "OTA about entry": "android:fragment=\"com.zinerom.settings.ZineRomOtaFragment\"" in about_text,
    "OTA English strings": "zinerom_ota_check_title" in en_text,
    "OTA Arabic strings": "zinerom_ota_check_title" in ar_text,
    "OTA manifest URL": "ota-manifest/stable.json" in en_text,
}
failed = [name for name, ok in checks.items() if not ok]
if failed:
    raise SystemExit("ZineROM Settings verification failed: " + ", ".join(failed))
print("ZineROM Settings verification passed")
PY
if [ $? -ne 0 ]; then
    LOGE "Failed to apply ZineROM Settings modifications"
    exit 1
fi

LOG_STEP_OUT
