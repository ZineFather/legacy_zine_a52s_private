#!/usr/bin/env bash
#
# Prepare generated binary inputs required by the ZineROM OneUI 7 A52s build.
# This script is safe to run on a clean checkout and is idempotent.
#

set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$SRC_DIR"

KSU_URL="https://github.com/KernelSU-Next/KernelSU-Next/releases/download/v3.2.0/KernelSU_Next_v3.2.0_33129-release.apk"
KSU_SHA256="96c2bbbf1b973461fe82dd1ed17f89deb86a6a5a9d7c4cf079bd32091131ef57"
KERNEL_ZIP_URL="https://github.com/bone-machine/android_kernel_samsung_sm7325_a52s_5g/releases/download/v3.2.0-legacy/bone-machine_2026-06-21_One-UI_KSU-Next-v3.2.0-legacy_a52sxq.zip"
KERNEL_ZIP_SHA256="5f3d151fe966858daf15ce3401c5a778ab65d2197e5ad922eefb838e077a588e"
KERNEL_OUT="$SRC_DIR/prebuilts/kernels/a52sxq"
ROOT_SRC="$SRC_DIR/root-optional"
APK="$ROOT_SRC/KernelSU_Next-v3.2.0.apk"

log() { printf '[prepare-ci-inputs] %s\n' "$*"; }

log "Checking official KernelSU Next v3.2.0 manager APK"
if [ ! -s "$APK" ] || ! printf '%s  %s\n' "$KSU_SHA256" "$APK" | sha256sum --check --status; then
    mkdir -p "$ROOT_SRC"
    curl --fail --location --retry 5 --retry-all-errors --retry-delay 5 \
        --silent --show-error "$KSU_URL" --output "$APK.tmp"
    printf '%s  %s\n' "$KSU_SHA256" "$APK.tmp" | sha256sum --check --status
    mv -f "$APK.tmp" "$APK"
fi
printf '%s  %s\n' "$KSU_SHA256" "$APK" | sha256sum --check --status
rm -rf "$ROOT_SRC/assets" "$ROOT_SRC/Magisk-v31.1.apk" "$ROOT_SRC/LICENSE_Magisk.txt"

log "Checking Zine Kernel with KernelSU Next (bone-machine v3.2.0-legacy)"
mkdir -p "$KERNEL_OUT"
if ! grep -a -q '5.4.289-bone-machine-qgki' "$KERNEL_OUT/boot.img" 2>/dev/null || \
        ! grep -a -q 'KernelSU' "$KERNEL_OUT/boot.img" 2>/dev/null; then
    KERNEL_TMP="$(mktemp -d)"
    curl --fail --location --retry 5 --retry-all-errors --retry-delay 5 \
        --silent --show-error "$KERNEL_ZIP_URL" --output "$KERNEL_TMP/kernel.zip"
    printf '%s  %s\n' "$KERNEL_ZIP_SHA256" "$KERNEL_TMP/kernel.zip" | sha256sum --check --status
    for img in boot.img dtbo.img vendor_boot.img; do
        unzip -p "$KERNEL_TMP/kernel.zip" "images/$img" > "$KERNEL_OUT/$img.tmp"
        test -s "$KERNEL_OUT/$img.tmp"
        mv -f "$KERNEL_OUT/$img.tmp" "$KERNEL_OUT/$img"
    done
    rm -rf "$KERNEL_TMP"
fi
grep -a -q '5.4.289-bone-machine-qgki' "$KERNEL_OUT/boot.img"
grep -a -q 'KernelSU' "$KERNEL_OUT/boot.img"
test -s "$KERNEL_OUT/dtbo.img"
test -s "$KERNEL_OUT/vendor_boot.img"
log "Zine Kernel with KernelSU Next is ready."

log "Checking ZineROM merged Wallpaper Resources APK"
WALLPAPER_APK="$SRC_DIR/unica/mods/wallpaper/wallpaper-res-merged.apk"
WALLPAPER_MIN_SIZE=$((300 * 1024 * 1024))
WALLPAPER_REPO_URL="https://github.com/ZineFather/legacy_zine_a52s_private/releases/download/zinerom-wallpapers-res/zinerom-wallpapers-res.apk"
wallpaper_apk_valid() {
    local apk="$1"
    [ -s "$apk" ] || return 1
    [ "$(stat -c %s "$apk")" -ge "$WALLPAPER_MIN_SIZE" ] || return 1
    python3 - "$apk" <<'PY'
import sys, zipfile
try:
    z = zipfile.ZipFile(sys.argv[1])
    names = z.namelist()
    ok = (
        "resources.arsc" in names
        and "AndroidManifest.xml" in names
        and "res/raw/resources_info.json" in names
        and not any(n.startswith("SEC-INF/") for n in names)
    )
    z.testzip()
except Exception:
    ok = False
sys.exit(0 if ok else 1)
PY
}
if wallpaper_apk_valid "$WALLPAPER_APK"; then
    log "Merged wallpaper APK already present and valid."
else
    rm -f "$WALLPAPER_APK" "$WALLPAPER_APK.tmp"
    if curl --fail --location --retry 3 --retry-delay 10 --silent --show-error --max-time 1200 \
            "$WALLPAPER_REPO_URL" --output "$WALLPAPER_APK.tmp"; then
        if wallpaper_apk_valid "$WALLPAPER_APK.tmp"; then
            mv -f "$WALLPAPER_APK.tmp" "$WALLPAPER_APK"
            log "Merged wallpaper APK downloaded ($(du -h "$WALLPAPER_APK" | cut -f1))."
        else
            rm -f "$WALLPAPER_APK.tmp"
            log "WARNING: downloaded merged wallpaper APK failed validation; using bundled S21 wallpapers."
        fi
    else
        rm -f "$WALLPAPER_APK.tmp"
        log "WARNING: merged wallpaper APK is not available; using bundled S21 wallpapers."
    fi
fi

log "Checking ZineROM Settings artwork"
python3 - <<'PY'
from pathlib import Path

root = Path(".")
art = root / "unica/mods/settings/SecSettings.apk/res/drawable-nodpi"
art.mkdir(parents=True, exist_ok=True)
required = {
    "zinerom_hero_banner.png": 15000,
    "zinerom_landscape_bg.png": 1000,
    "zinerom_logo.png": 1000,
}
def valid_png(path, min_size):
    try:
        if path.stat().st_size < min_size:
            return False
        with path.open("rb") as fh:
            return fh.read(8) == b"\x89PNG\r\n\x1a\n"
    except Exception:
        return False

logo_ok = valid_png(art / "zinerom_logo.png", required["zinerom_logo.png"])
if logo_ok and all(
    valid_png(art / name, min_size)
    for name, min_size in required.items()
    if name != "zinerom_logo.png"
):
    print("Settings artwork already present.")
    raise SystemExit(0)

try:
    from PIL import Image, ImageDraw
except ImportError:
    print("Pillow is not installed; skipping ZineROM Settings artwork regeneration.")
    raise SystemExit(0)

source = root / "readme-res/file_00000000920472468c600f5ff5ddbb49.png"
if not source.is_file():
    print("Source artwork is missing; skipping ZineROM Settings artwork regeneration.")
    raise SystemExit(0)

img = Image.open(source).convert("RGB")

def cover(image, width, height):
    ratio = max(width / image.width, height / image.height)
    resized = image.resize(
        (max(1, int(image.width * ratio + 0.5)), max(1, int(image.height * ratio + 0.5))),
        Image.LANCZOS,
    )
    left = (resized.width - width) // 2
    top = (resized.height - height) // 2
    return resized.crop((left, top, left + width, top + height))

# Wide official ZineROM banner for the Settings homepage header.
hero = cover(img, 1392, 752)
hero.save(art / "zinerom_hero_banner.png", optimize=True)

# Keep the repository ZineROM logo when it is already a valid image.
if not logo_ok:
    # Crop the Z mark on the left side of the official banner for the round logo.
    limit_x = int(img.width * 0.40)
    pixels = img.load()
    xs, ys = [], []
    for y in range(img.height):
        for x in range(limit_x):
            r, g, b = pixels[x, y]
            if max(r, g, b) > 125 and (b > 120 or (r > 170 and g > 170 and b > 170)):
                xs.append(x)
                ys.append(y)
    if not xs or not ys:
        logo = img.crop((0, 0, img.height, img.height))
    else:
        x0, x1 = min(xs), max(xs)
        y0, y1 = min(ys), max(ys)
        side = max(x1 - x0, y1 - y0, 240)
        side = int(side * 1.35)
        cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
        left = max(0, min(img.width - side, cx - side // 2))
        top = max(0, min(img.height - side, cy - side // 2))
        logo = img.crop((left, top, left + side, top + side))
    logo = logo.resize((512, 512), Image.LANCZOS)
    logo.save(art / "zinerom_logo.png", optimize=True)

# Portrait dark blue/purple gradient for the About page header.
w, h = 752, 1392
gradient = Image.new("RGB", (w, h))
draw = ImageDraw.Draw(gradient)
for y in range(h):
    t = y / max(1, h - 1)
    r = int(9 + (76 - 9) * t)
    g = int(14 + (38 - 14) * t)
    b = int(38 + (120 - 38) * t)
    draw.line([(0, y), (w, y)], fill=(r, g, b))
gradient.save(art / "zinerom_landscape_bg.png", optimize=True)

print("Generated ZineROM Settings artwork.")
PY

log "CI inputs are ready."
