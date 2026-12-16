#!/usr/bin/env bash
#
# Prepare generated binary inputs required by the ZineROM OneUI 7 A52s build.
# This script is safe to run on a clean checkout and is idempotent.
#

set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$SRC_DIR"

MAGISK_URL="https://github.com/topjohnwu/Magisk/releases/download/v31.1/Magisk-v31.1.apk"
MAGISK_SHA256="89cefac0a318afa39fb3880c45c87b036c05bc1ebf02a7a715b7f8d7c26ac6e7"
ROOT_SRC="$SRC_DIR/root-optional"
APK="$ROOT_SRC/Magisk-v31.1.apk"

log() { printf '[prepare-ci-inputs] %s\n' "$*"; }

log "Checking official Magisk v31.1 APK"
if [ ! -s "$APK" ] || ! printf '%s  %s\n' "$MAGISK_SHA256" "$APK" | sha256sum --check --status; then
    mkdir -p "$ROOT_SRC"
    curl --fail --location --retry 5 --retry-all-errors --retry-delay 5 \
        --silent --show-error "$MAGISK_URL" --output "$APK.tmp"
    printf '%s  %s\n' "$MAGISK_SHA256" "$APK.tmp" | sha256sum --check --status
    mv -f "$APK.tmp" "$APK"
fi
printf '%s  %s\n' "$MAGISK_SHA256" "$APK" | sha256sum --check --status

log "Extracting official Magisk root assets"
mkdir -p "$ROOT_SRC/assets"
unzip -p "$APK" assets/boot_patch.sh > "$ROOT_SRC/assets/boot_patch.sh"
unzip -p "$APK" assets/util_functions.sh > "$ROOT_SRC/assets/util_functions.sh"
unzip -p "$APK" lib/arm64-v8a/libmagiskboot.so > "$ROOT_SRC/assets/magiskboot"
unzip -p "$APK" lib/arm64-v8a/libmagisk.so > "$ROOT_SRC/assets/magisk"
unzip -p "$APK" lib/arm64-v8a/libmagiskinit.so > "$ROOT_SRC/assets/magiskinit"
unzip -p "$APK" lib/arm64-v8a/libinit-ld.so > "$ROOT_SRC/assets/init-ld"
chmod 0755 "$ROOT_SRC/assets/boot_patch.sh" \
    "$ROOT_SRC/assets/magiskboot" "$ROOT_SRC/assets/magisk" \
    "$ROOT_SRC/assets/magiskinit"

log "Checking Zine Kernel Optimized boot image"
python3 - <<'PY'
from pathlib import Path
import hashlib

path = Path("prebuilts/kernels/a52sxq/boot.img")
data = path.read_bytes()
old_sha = "2d51c8b1f5cff456dbd2d6f47874f680aaa5a58ae5d5583ef13f48c82b5b1ddb"
new_sha = "e35c465c29fa9646de54ac0bc205eb974256a0babb3df6244df48201ac2d5283"
actual = hashlib.sha256(data).hexdigest()
if actual == new_sha:
    print("Kernel boot image already has the Zine branding.")
elif actual == old_sha:
    patched = data
    for old, new in [
        (b"5.4.290-android11-2-3a78d0f0ea69-rio-a52sxq",
         b"5.4.290-Zine-Kernel-Optimized-@ZineFather-7"),
        (b"utkustnr@eos-merc", b"ZineFather@A52s5G"),
    ]:
        patched = patched.replace(old, new)
    if len(patched) != len(data):
        raise SystemExit("Kernel boot image patch changed the file size.")
    # Normalize the gzip OS byte in the ramdisk header to match the verified image.
    if patched[45281289] == 3:
        patched = patched[:45281289] + b"\xff" + patched[45281290:]
    if hashlib.sha256(patched).hexdigest() != new_sha:
        raise SystemExit("Kernel boot image patch hash mismatch.")
    path.write_bytes(patched)
    print("Patched kernel boot image to the verified Zine branding.")
else:
    raise SystemExit(f"Unexpected kernel boot image SHA-256: {actual}")
PY

log "Checking ZineROM Settings artwork"
python3 - <<'PY'
from pathlib import Path

root = Path(".")
art = root / "unica/mods/settings/SecSettings.apk/res/drawable-nodpi"
art.mkdir(parents=True, exist_ok=True)
required = [
    "zinerom_hero_banner.png",
    "zinerom_landscape_bg.png",
    "zinerom_logo.png",
]
if all((art / name).is_file() and (art / name).stat().st_size > 0 for name in required):
    print("Settings artwork already present.")
    raise SystemExit(0)

from PIL import Image, ImageDraw

source = root / "readme-res/file_00000000920472468c600f5ff5ddbb49.png"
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
