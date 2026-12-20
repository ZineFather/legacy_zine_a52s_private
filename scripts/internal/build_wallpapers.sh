#!/usr/bin/env bash
#
# Build the merged ZineROM wallpaper-res APK (all Samsung device wallpapers,
# static + live) from pinned public sources.
#
# Usage: bash scripts/internal/build_wallpapers.sh [output-apk]
#
# Requirements in PATH: java (17+), ffmpeg, ffprobe, python3, zipalign, apksigner
# Optional env:
#   APKTOOL_JAR        path to apktool jar (default: /tmp/zinerom_tools/apktool.jar)
#   WALLPAPER_WORK_DIR work directory (default: /tmp/zinerom_wallpapers_build)
#
set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="${WALLPAPER_WORK_DIR:-/tmp/zinerom_wallpapers_build}"
OUT="${1:-$SRC_DIR/out/zinerom-wallpapers-res.apk}"
APKTOOL_JAR="${APKTOOL_JAR:-/tmp/zinerom_tools/apktool.jar}"
DL="$WORK/downloads"
SRC="$WORK/src"

log() { printf '[build-wallpapers] %s\n' "$*"; }

# Pinned sources
JEWEL_URL="https://codeload.github.com/FasterMars16/Jewel/tar.gz/3b39354301bb32fe51e7023b6bc1b8c7640f03c9"
JEWEL_SHA="9b4798f023cb0fe1c9f8d2dc0c652799d3e2811b88a5b71d3d77e15934a8f1bc"
V14_URL="https://archive.org/download/com.samsung.android.wallpaper.res-14/com.samsung.android.wallpaper.res%2014.apk"
V14_SHA="d5befa0be95a43b779b26cf67322e7d754f7a4522627cbfd9b9de29a7ceacdd9"
S24U_URL="https://pixeldrain.com/api/file/Hzh5KJmp"
S24U_SHA="5200a8fcfa1fd897053bb45a7d40ab4b233be835635465f718bac57629812583"
REPH_BASE="https://github.com/Tekkwn1/Reph-Android-Wallpapers-Port/releases/download/1.0"
S22_SHA="33a8097a7382529ee598784d21cbea6ff2d89c2426d224e7c7c376805a39484a"
S24U_AOD_SHA="c8fb09fab7b0dc4b8da9ece2c3af9a8f5768d7a8d02fbbfd2358b56b907529f4"
S25E_SHA="fe03658b32b08210bad78c8176b0dceed7b1b18d53bc7500a2d03a2ce081f2e2"
BASE_APK_SHA="5ae8697d57ca9637b3fb4095074183fcf99de93706f13d04a386092170b7ffbe"
EXPECTED_ENTRIES="192"

mkdir -p "$DL" "$SRC" "$(dirname "$OUT")"

fetch() {
    local name="$1" url="$2" sha="$3" out="$DL/$1"
    if [ -s "$out" ] && printf '%s  %s\n' "$sha" "$out" | sha256sum --check --status; then
        return 0
    fi
    log "Downloading $name"
    rm -f "$out"
    curl --fail --location --retry 5 --retry-all-errors --retry-delay 5 \
        --silent --show-error "$url" --output "$out"
    printf '%s  %s\n' "$sha" "$out" | sha256sum --check --status || {
        log "Checksum mismatch for $name"
        rm -f "$out"
        exit 1
    }
}

log "Step 1/7: downloading pinned wallpaper sources"
fetch "jewel.tar.gz" "$JEWEL_URL" "$JEWEL_SHA"
fetch "wallpaper-res-14.apk" "$V14_URL" "$V14_SHA"
fetch "s24u_module.zip" "$S24U_URL" "$S24U_SHA"
fetch "s22.apk" "$REPH_BASE/Galaxy.S22._.S22%2B.Live.Wallpapers.apk" "$S22_SHA"
fetch "s24u_aod.apk" "$REPH_BASE/S24.ultra.Wallpaper.AOD.%40tekkwn1.apk" "$S24U_AOD_SHA"
fetch "s25e.apk" "$REPH_BASE/Galaxy.S25.Edge.Wallpaper.%40tekkwn1.2.apk" "$S25E_SHA"

log "Step 2/7: assembling base wallpaper-res APK from repository parts"
BASE_APK="$SRC/base_wallpaper-res.apk"
cat "$SRC_DIR"/unica/mods/wallpaper/wallpaper-res.apk.part-* > "$BASE_APK"
printf '%s  %s\n' "$BASE_APK_SHA" "$BASE_APK" | sha256sum --check --status

log "Step 3/7: decoding APKs with apktool"
BASE_DEC="$SRC/base_dec"
V14_DEC="$SRC/v14_dec"
MERGED_DEC="$SRC/merged_dec"
rm -rf "$BASE_DEC" "$V14_DEC" "$MERGED_DEC"
java -Xmx4g -jar "$APKTOOL_JAR" d -f -o "$BASE_DEC" "$BASE_APK" > "$SRC/apktool_d_base.log" 2>&1
java -Xmx4g -jar "$APKTOOL_JAR" d -f -o "$V14_DEC" "$DL/wallpaper-res-14.apk" > "$SRC/apktool_d_v14.log" 2>&1

log "Step 4/7: extracting Jewel collection"
JEWEL_DIR="$SRC/jewel"
rm -rf "$JEWEL_DIR"
mkdir -p "$JEWEL_DIR"
tar -xzf "$DL/jewel.tar.gz" -C "$JEWEL_DIR"
JEWEL_RES="$(find "$JEWEL_DIR" -maxdepth 5 -type d -path '*/app/src/main/res' | head -n 1)"
[ -n "$JEWEL_RES" ] || { log "Jewel res directory not found"; exit 1; }

REPH_DIR="$SRC/reph"
rm -rf "$REPH_DIR"
mkdir -p "$REPH_DIR"
cp "$DL/s22.apk" "$DL/s24u_aod.apk" "$DL/s25e.apk" "$REPH_DIR/"

log "Step 5/7: merging and optimizing wallpapers (this takes ~10 minutes)"
python3 "$SRC_DIR/scripts/internal/merge_wallpapers.py" \
    --base "$BASE_DEC" \
    --v14 "$V14_DEC" \
    --jewel-res "$JEWEL_RES" \
    --s24u-module "$DL/s24u_module.zip" \
    --reph "$REPH_DIR" \
    --out "$MERGED_DEC" \
    --ffmpeg "$(command -v ffmpeg)" \
    --ffprobe "$(command -v ffprobe)"

# Free disk space before the APK build (keep merged tree only).
if [ "${WALLPAPER_KEEP_SOURCES:-0}" != "1" ]; then
    rm -rf "$JEWEL_DIR" "$BASE_DEC" "$V14_DEC" "$REPH_DIR" "$SRC/base_wallpaper-res.apk" "$DL"
fi

# Never ship Samsung's SEC-INF / META-INF leftovers in the rebuilt APK.
rm -rf "$MERGED_DEC/unknown/SEC-INF" "$MERGED_DEC/original/META-INF" "$MERGED_DEC/build"

log "Step 6/7: building and signing APK"
UNSIGNED_APK="$SRC/wallpapers_unsigned.apk"
ALIGNED_APK="$SRC/wallpapers_aligned.apk"
rm -f "$UNSIGNED_APK" "$ALIGNED_APK" "$OUT" "$OUT.idsig"
java -Xmx4g -jar "$APKTOOL_JAR" b -j 4 -o "$UNSIGNED_APK" "$MERGED_DEC" > "$SRC/apktool_b.log" 2>&1
zipalign -p 4 -f "$UNSIGNED_APK" "$ALIGNED_APK"
rm -f "$UNSIGNED_APK"
apksigner sign \
    --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true \
    --key "$SRC_DIR/security/aosp_platform.pk8" \
    --cert "$SRC_DIR/security/aosp_platform.x509.pem" \
    --min-sdk-version 24 \
    --out "$OUT" "$ALIGNED_APK"
rm -f "$ALIGNED_APK" "$OUT.idsig"

log "Step 7/7: verifying APK"
apksigner verify --verbose "$OUT" | head -n 6
python3 - "$OUT" "$EXPECTED_ENTRIES" <<'PY'
import json, sys, zipfile
apk, expected_entries = sys.argv[1], int(sys.argv[2])
z = zipfile.ZipFile(apk)
names = z.namelist()
assert "resources.arsc" in names and "AndroidManifest.xml" in names, "missing core apk entries"
assert "res/raw/resources_info.json" in names, "missing resources_info.json"
assert not any(n.startswith("SEC-INF/") for n in names), "unexpected SEC-INF leftovers"
info = json.loads(z.read("res/raw/resources_info.json"))
phone = info["phone"]
# The picker resolves wallpapers by resource name (extension in JSON is not used),
# so compare file stems for static entries and exact names for live videos.
stems = set()
for n in names:
    if n.startswith("res/raw/") or n.startswith("res/drawable"):
        stems.add(n.rsplit("/", 1)[-1].rsplit(".", 1)[0])
missing = []
for e in phone:
    stem = e["filename"].rsplit(".", 1)[0]
    if stem not in stems:
        missing.append(e["filename"])
assert not missing, f"resources_info references missing files: {missing[:5]}"
idx = [e["index"] for e in phone]
assert len(set(idx)) == len(idx), "duplicate indices in resources_info.json"
static = sum(1 for e in phone if e.get("type") == 0)
live = sum(1 for e in phone if e.get("type") == 8)
print(f"entries={len(names)} static={static} live={live} total_listed={len(phone)}")
assert static >= 70 and live >= 45, f"unexpected wallpaper counts: static={static} live={live}"
assert len(names) >= expected_entries, f"unexpected entry count: {len(names)}"
PY
log "Done: $OUT ($(du -h "$OUT" | cut -f1))"
sha256sum "$OUT"
