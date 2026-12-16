#!/usr/bin/env bash
#
# Verify or patch kernel module vermagic for Zine Kernel Optimized.
#
# Usage:
#   verify_kernel_modules.sh [--patch] <work_dir>
#
# The kernel image uses the 43-byte release string
#   5.4.290-Zine-Kernel-Optimized-@ZineFather-7
# which is the same length as the original Rio string
#   5.4.290-android11-2-3a78d0f0ea69-rio-a52sxq
# so module vermagic strings can be updated in place without changing size.
#
# The kernel source config has CONFIG_MODULE_SIG unset, so unsigned modules are
# accepted. Symbol CRCs are unaffected because the kernel code itself is not
# changed, only the release string.

set -euo pipefail

PATCH=false
if [ "${1:-}" = "--patch" ]; then
    PATCH=true
    shift
fi

WORK_DIR="${1:-}"
if [ -z "$WORK_DIR" ] || [ ! -d "$WORK_DIR" ]; then
    echo "Usage: verify_kernel_modules.sh [--patch] <work_dir>" >&2
    exit 2
fi

OLD_RELEASE="5.4.290-android11-2-3a78d0f0ea69-rio-a52sxq"
NEW_RELEASE="5.4.290-Zine-Kernel-Optimized-@ZineFather-7"
VERMAGIC_SUFFIX=" SMP preempt mod_unload modversions aarch64"

python3 - "$WORK_DIR" "$PATCH" "$OLD_RELEASE" "$NEW_RELEASE" "$VERMAGIC_SUFFIX" <<'PY'
import pathlib
import re
import sys

work_dir = pathlib.Path(sys.argv[1])
patch = sys.argv[2].lower() == "true"
old_release = sys.argv[3].encode()
new_release = sys.argv[4].encode()
suffix = sys.argv[5].encode()

if len(old_release) != len(new_release):
    raise SystemExit("Release strings must have the same byte length")

old_vermagic = old_release + suffix
new_vermagic = new_release + suffix

modules = sorted(work_dir.rglob("*.ko"))
compressed = []
for pattern in ("*.ko.xz", "*.ko.gz", "*.ko.zst"):
    compressed.extend(work_dir.rglob(pattern))

if compressed:
    print("Compressed kernel modules found; cannot verify them safely:", file=sys.stderr)
    for path in sorted(compressed):
        print(f"  {path.relative_to(work_dir)}", file=sys.stderr)
    raise SystemExit(1)

if not modules:
    print("WARNING: no .ko kernel modules found in work directory; module compatibility was not verified.")
    raise SystemExit(0)

already_new = 0
patched = 0
incompatible = []
missing = []
failed = []

for path in modules:
    rel = path.relative_to(work_dir)
    try:
        data = path.read_bytes()
    except OSError as exc:
        failed.append((rel, f"read error: {exc}"))
        continue

    if new_vermagic in data:
        already_new += 1
        continue

    if old_vermagic in data:
        if patch:
            updated = data.replace(old_vermagic, new_vermagic)
            if old_vermagic in updated or new_vermagic not in updated:
                failed.append((rel, "in-place vermagic update did not complete"))
                continue
            path.write_bytes(updated)
            patched += 1
        else:
            incompatible.append((rel, "old Rio vermagic present"))
        continue

    match = re.search(rb"vermagic=([^\x00]+)\x00", data)
    if match:
        incompatible.append((rel, "vermagic=" + match.group(1).decode("utf-8", "replace")))
    else:
        missing.append(rel)

print(f"Kernel modules scanned: {len(modules)}")
print(f"Already on Zine Kernel release: {already_new}")
print(f"Patched to Zine Kernel release: {patched}")

if failed:
    print("Failed modules:", file=sys.stderr)
    for rel, reason in failed:
        print(f"  {rel}: {reason}", file=sys.stderr)
if incompatible:
    print("Incompatible modules:", file=sys.stderr)
    for rel, reason in incompatible[:20]:
        print(f"  {rel}: {reason}", file=sys.stderr)
    if len(incompatible) > 20:
        print(f"  ... and {len(incompatible) - 20} more", file=sys.stderr)
if missing:
    print("Modules without a readable vermagic string:", file=sys.stderr)
    for rel in missing[:20]:
        print(f"  {rel}", file=sys.stderr)
    if len(missing) > 20:
        print(f"  ... and {len(missing) - 20} more", file=sys.stderr)

if failed or incompatible or missing:
    raise SystemExit(1)

# Read back patched files to prove the final vermagic is correct.
if patch and patched:
    for path in modules:
        data = path.read_bytes()
        if new_vermagic not in data:
            print(f"Post-patch verification failed: {path.relative_to(work_dir)}", file=sys.stderr)
            raise SystemExit(1)
    print("Post-patch verification passed for every kernel module.")

print("All kernel modules have matching vermagic.")
PY
