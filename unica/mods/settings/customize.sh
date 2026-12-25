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

# The OTA fragment is stored as split parts. Part 02 duplicates the tail of
# part 01, so reassemble the fragment from parts 00, 01 and 03.
ota_fragment = mod / "smali_classes3/com/zinerom/settings/ZineRomOtaFragment.smali"
if not ota_fragment.is_file():
    ota_dir = ota_fragment.parent
    ota_parts = [
        ota_dir / "ZineRomOtaFragment.smali.part00",
        ota_dir / "ZineRomOtaFragment.smali.part01",
        ota_dir / "ZineRomOtaFragment.smali.part03",
    ]
    missing_parts = [p.name for p in ota_parts if not p.is_file()]
    if missing_parts:
        raise SystemExit("Missing ZineROM OTA fragment parts: " + ", ".join(missing_parts))
    ota_fragment.write_bytes(b"".join(p.read_bytes() for p in ota_parts))
    print("Reassembled ZineRomOtaFragment.smali from parts")

# Add new resources and smali without replacing any original Samsung file.
new_files = [
    "res/drawable-nodpi/zinerom_logo.png",
    "res/drawable-nodpi/zinerom_hero_banner.png",
    "res/drawable-nodpi/zinerom_landscape_bg.png",
    "res/layout/zinerom_settings_header.xml",
    "res/layout/zinerom_about_header.xml",
    "res/xml/zinerom_about_settings.xml",
    "res/xml/zinerom_ota_settings.xml",
    "res/xml/zinerom_refresh_settings.xml",
    "res/values/zinerom_arrays.xml",
    "res/values-ar/zinerom_arrays.xml",
    "smali_classes3/com/zinerom/settings/ZineRomAboutFragment.smali",
    "smali_classes3/com/zinerom/settings/ZineRomOtaFragment.smali",
    "smali_classes3/com/zinerom/settings/ZineRomRefreshFragment.smali",
]
for rel in new_files:
    src = mod / rel
    if not src.is_file():
        raise SystemExit(f"Missing ZineROM Settings overlay file: {rel}")
    dst = apk / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)
    print(f"Added {rel}")

# Copy every ZineRomOtaFragment inner-class smali file.
for src in sorted((mod / "smali_classes3/com/zinerom/settings").glob("ZineRomOtaFragment$*.smali")):
    rel = "smali_classes3/com/zinerom/settings/" + src.name
    dst = apk / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)
    print(f"Added {rel}")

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

# Locale resources take precedence over the default values folder, so rename
# the Software information title in every English locale that defines it.
for strings_xml in sorted((apk / "res").glob("values-en*/strings.xml")):
    if strings_xml.parent.name == "values-en-rDI":
        continue
    locale_text = strings_xml.read_text(encoding="utf-8")
    if 'name="device_info_software_title"' not in locale_text:
        continue
    locale_text = re.sub(
        r'(<string\s+name="device_info_software_title"[^>]*>).*?(</string>)',
        r'\g<1>ZineROM information\g<2>',
        locale_text,
        flags=re.S,
    )
    strings_xml.write_text(locale_text, encoding="utf-8")
    print(f"Updated device_info_software_title in {strings_xml.relative_to(apk)}")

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
ota_text = (apk / "res/xml/zinerom_ota_settings.xml").read_text(encoding="utf-8")
refresh_text = (apk / "res/xml/zinerom_refresh_settings.xml").read_text(encoding="utf-8")
smali_text = (apk / "smali_classes3/com/zinerom/settings/ZineRomAboutFragment.smali").read_text(encoding="utf-8")
en_locale_files = [
    p for p in sorted((apk / "res").glob("values-en*/strings.xml"))
    if p.parent.name != "values-en-rDI"
    and 'name="device_info_software_title"' in p.read_text(encoding="utf-8")
]

checks = {
    "banner preference": "zinerom_about" in top_xml.read_text(encoding="utf-8"),
    "about page XML": (apk / "res/xml/zinerom_about_settings.xml").is_file(),
    "about fragment": (apk / "smali_classes3/com/zinerom/settings/ZineRomAboutFragment.smali").is_file(),
    "OTA page XML": (apk / "res/xml/zinerom_ota_settings.xml").is_file(),
    "OTA fragment": (apk / "smali_classes3/com/zinerom/settings/ZineRomOtaFragment.smali").is_file(),
    "OTA inner classes": len(list((apk / "smali_classes3/com/zinerom/settings").glob("ZineRomOtaFragment$*.smali"))) >= 12,
    "English strings": "About ZineROM" in en_text,
    "Software info title in English locales": len(en_locale_files) >= 3 and all(
        "ZineROM information" in p.read_text(encoding="utf-8") for p in en_locale_files
    ),
    "OTA English strings": "Software Updates" in en_text,
    "Arabic strings": "حول ZineROM" in ar_text,
    "Arabic support group": "مجموعة الدعم" in ar_text,
    "Arabic telegram channel": "قناة تيليجرام" in ar_text,
    "Arabic report bug": "الإبلاغ عن مشكلة" in ar_text,
    "Arabic kernel info": "معلومات الكيرنل" in ar_text,
    "Arabic developer": "المطور" in ar_text,
    "support group entry": "zinerom_support_group" in about_text,
    "telegram group entry": "zinerom_telegram_group" in about_text,
    "updates channel entry": "zinerom_updates_channel" in about_text,
    "OTA entry in about page": "zinerom_ota" in about_text,
    "OTA current key": "zinerom_ota_current" in ota_text,
    "OTA check key": "zinerom_ota_check" in ota_text,
    "OTA download key": "zinerom_ota_download" in ota_text,
    "OTA install key": "zinerom_ota_install" in ota_text,
    "refresh page XML": (apk / "res/xml/zinerom_refresh_settings.xml").is_file(),
    "refresh fragment": (apk / "smali_classes3/com/zinerom/settings/ZineRomRefreshFragment.smali").is_file(),
    "refresh entry in about page": "zinerom_refresh" in about_text,
    "refresh mode key": "zinerom_refresh_mode" in refresh_text,
    "refresh entries array": "zinerom_refresh_entries" in (apk / "res/values/zinerom_arrays.xml").read_text(encoding="utf-8"),
    "refresh values array": "zinerom_refresh_values" in (apk / "res/values/zinerom_arrays.xml").read_text(encoding="utf-8"),
    "support group URL": links.get("SUPPORT_GROUP_URL", "") in en_text,
    "telegram group URL": links.get("TELEGRAM_GROUP_URL", "") in en_text,
    "updates channel URL": links.get("UPDATES_CHANNEL_URL", "") in en_text,
    "report bug URL": links.get("REPORT_BUG_URL", "") in en_text,
    "XDA thread URL": links.get("XDA_THREAD_URL", "") in en_text,
    "XDA entry in about page": "zinerom_xda_thread" in about_text,
    "no old Telegram link": ("custom" + "romguy") not in en_text and ("custom" + "romguy") not in ar_text and ("custom" + "romguy") not in smali_text,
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
