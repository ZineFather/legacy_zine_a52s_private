#!/usr/bin/env bash
set -euo pipefail
: "${GITHUB_TOKEN:=${GH_TOKEN:-}}"
: "${GITHUB_REPOSITORY:=ZineFather/legacy_zine_a52s_private}"
: "${MANIFEST_BRANCH:=ota-manifest}"
: "${RELEASE_TAG_PREFIX:=zinerom-oneui7-a52sxq}"
: "${RELEASE_NAME_PREFIX:=ZineROM OneUI 7 (A52s)}"
: "${BUILD_NUMBER:=${GITHUB_RUN_NUMBER:-${ZINEROM_BUILD_NUMBER:-}}}"
[ -n "$GITHUB_TOKEN" ] || { echo "GITHUB_TOKEN/GH_TOKEN is required" >&2; exit 1; }
[ -n "${BUILD_NUMBER:-}" ] || { echo "BUILD_NUMBER is required" >&2; exit 1; }
[ -n "${ZIP_PATH:-}" ] || { echo "ZIP_PATH is required" >&2; exit 1; }
[ -n "${ZIP_NAME:-}" ] || { echo "ZIP_NAME is required" >&2; exit 1; }
if [ -z "${ZIP_SHA256:-}" ]; then
    ZIP_SHA256="$(sha256sum "$ZIP_PATH" | cut -d ' ' -f 1)"
fi
if [ -z "${ZIP_SIZE:-}" ]; then
    ZIP_SIZE="$(stat -c %s "$ZIP_PATH")"
fi
echo "BUILD_NUMBER=$BUILD_NUMBER ZIP_SHA256=$ZIP_SHA256 ZIP_SIZE=$ZIP_SIZE"
# rest of original script follows...
echo "Placeholder - need full content"