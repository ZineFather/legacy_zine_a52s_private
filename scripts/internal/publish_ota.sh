#!/usr/bin/env bash
#
# Copyright (C) 2025 Salvo Giangreco
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.
#

set -euo pipefail

# publish_ota.sh — Publish a ZineROM build as a GitHub release and update the
# OTA manifest on the ota-manifest branch.
#
# Required env:
#   GITHUB_TOKEN / GH_TOKEN   GitHub token with contents:write
#   BUILD_NUMBER              ZineROM build number (ZINEROM_BUILD_NUMBER)
#   ZIP_PATH                  path to the flashable ROM zip
#   ZIP_NAME                  filename of the flashable ROM zip
#   ZIP_SHA256                sha256 of the flashable ROM zip
#   ZIP_SIZE                  size in bytes of the flashable ROM zip
#   MANIFEST_BRANCH            branch holding stable.json (default: ota-manifest)
#
# Optional env:
#   GITHUB_REPOSITORY         owner/repo (default: ZineFather/legacy_zine_a52s_private)
#   RELEASE_TAG_PREFIX        (default: zinerom-oneui7-a52sxq)
#   RELEASE_NAME_PREFIX       (default: ZineROM OneUI 7 (A52s))
#   OTA_PARTS_DIR             directory with OTA fragment smali (default: unica/mods/settings/ota-src)

: "${GITHUB_TOKEN:=${GH_TOKEN:-}}"
: "${GITHUB_REPOSITORY:=ZineFather/legacy_zine_a52s_private}"
: "${MANIFEST_BRANCH:=ota-manifest}"
: "${RELEASE_TAG_PREFIX:=zinerom-oneui7-a52sxq}"
: "${RELEASE_NAME_PREFIX:=ZineROM OneUI 7 (A52s)}"

[ -n "$GITHUB_TOKEN" ] || { echo "GITHUB_TOKEN/GH_TOKEN is required" >&2; exit 1; }
[ -n "${BUILD_NUMBER:-}" ] || { echo "BUILD_NUMBER is required" >&2; exit 1; }
[ -n "${ZIP_PATH:-}" ] || { echo "ZIP_PATH is required" >&2; exit 1; }
[ -n "${ZIP_NAME:-}" ] || { echo "ZIP_NAME is required" >&2; exit 1; }
[ -n "${ZIP_SHA256:-}" ] || { echo "ZIP_SHA256 is required" >&2; exit 1; }
[ -n "${ZIP_SIZE:-}" ] || { echo "ZIP_SIZE is required" >&2; exit 1; }

OWNER="${GITHUB_REPOSITORY%%/*}"
REPO="${GITHUB_REPOSITORY#*/}"
TAG="${RELEASE_TAG_PREFIX}-${BUILD_NUMBER}"
API="https://api.github.com"
AUTH="Authorization: Bearer $GITHUB_TOKEN"
ACCEPT="Accept: application/vnd.github+json"

api_curl() {
    curl --fail --silent --show-error --location \
        -H "$AUTH" -H "$ACCEPT" -H "X-GitHub-Api-Version: 2022-11-28" \
        "$@"
}

log() { printf '[publish-ota] %s\n' "$*"; }

# ---------------------------------------------------------------------------
# 1. Create or update the GitHub release + upload the zip asset.
# ---------------------------------------------------------------------------
log "Publishing release $TAG"
RELEASE_JSON=$(api_curl "$API/repos/$OWNER/$REPO/releases/tags/$TAG" 2>/dev/null || true)
RELEASE_ID=$(printf '%s' "$RELEASE_JSON" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("id",""))' 2>/dev/null || true)
if [ -z "$RELEASE_ID" ]; then
    PAYLOAD=$(python3 - "$TAG" "$BUILD_NUMBER" "$RELEASE_NAME_PREFIX" <<'PY'
import json, sys
tag, build, prefix = sys.argv[1:4]
print(json.dumps({
    "tag_name": tag,
    "name": f"{prefix} - Build {build}",
    "body": f"ZineROM OneUI 7 for Galaxy A52s 5G (SM-A528B) - build {build}.",
    "draft": False,
    "prerelease": False,
}))
PY
)
    RELEASE_JSON=$(api_curl -X POST "$API/repos/$OWNER/$REPO/releases" -d "$PAYLOAD")
    RELEASE_ID=$(printf '%s' "$RELEASE_JSON" | python3 -c 'import sys,json; print(json.load(sys.stdin)["id"])')
fi

UPLOAD_URL=$(printf '%s' "$RELEASE_JSON" | python3 -c 'import sys,json; print(json.load(sys.stdin)["upload_url"].split("{",1)[0])')
log "Uploading $ZIP_NAME to release $RELEASE_ID"
ASSET_JSON=$(curl --fail --silent --show-error --location \
    -H "$AUTH" -H "Content-Type: application/zip" \
    --data-binary "@$ZIP_PATH" \
    "$UPLOAD_URL?name=$ZIP_NAME")
ASSET_ID=$(printf '%s' "$ASSET_JSON" | python3 -c 'import sys,json; print(json.load(sys.stdin)["id"])')
DOWNLOAD_URL="https://github.com/$OWNER/$REPO/releases/download/$TAG/$ZIP_NAME"
log "Release asset: $DOWNLOAD_URL"

# ---------------------------------------------------------------------------
# 2. Update stable.json on the manifest branch.
# ---------------------------------------------------------------------------
PARTS_FILE="${OTA_PARTS_DIR:-unica/mods/settings/ota-src}/ota_parts.json"
if [ ! -f "$PARTS_FILE" ]; then
    # Fall back: build parts list from the smali part files.
    PARTS_FILE="$WORK_DIR/ota_parts.json"
    python3 - "$PARTS_FILE" "${OTA_PARTS_DIR:-unica/mods/settings/ota-src}" <<'PY'
import glob, json, os, sys
out, src = sys.argv[1:3]
smali_dir = os.path.join(src, "smali")
parts = []
for p in sorted(glob.glob(os.path.join(smali_dir, "*.smali.part*"))):
    parts.append({"file": os.path.relpath(p, src), "sha256": __import__("hashlib").sha256(open(p,"rb").read()).hexdigest()})
json.dump(parts, open(out, "w"))
PY
fi

MANIFEST_FILE="$WORK_DIR/stable.json"
python3 - "$MANIFEST_FILE" "$PARTS_FILE" "$BUILD_NUMBER" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$ZIP_NAME" "$ZIP_SIZE" "$ZIP_SHA256" "$TAG" <<'PY'
import json, sys
out, parts_path, build, date, filename, size, sha, tag = sys.argv[1:9]
parts = json.load(open(parts_path))
manifest = {
    "schema": 1,
    "version": build,
    "build_date": date,
    "name": "ZineROM OneUI 7",
    "filename": filename,
    "size": int(size),
    "sha256": sha,
    "release_tag": tag,
    "release_url": f"https://github.com/ZineFather/legacy_zine_a52s_private/releases/tag/{tag}",
    "download_url": f"https://github.com/ZineFather/legacy_zine_a52s_private/releases/download/{tag}/{filename}",
    "parts": parts,
}
json.dump(manifest, open(out, "w"), indent=2)
open(out, "a").write("\n")
PY
cat "$MANIFEST_FILE"

# ---------------------------------------------------------------------------
# 3. Commit stable.json to the manifest branch.
# ---------------------------------------------------------------------------
log "Updating stable.json on $MANIFEST_BRANCH"
CONTENT_B64=$(base64 -w0 "$MANIFEST_FILE")
EXISTING_SHA=$(api_curl "$API/repos/$OWNER/$REPO/contents/stable.json?ref=$MANIFEST_BRANCH" 2>/dev/null | python3 -c 'import sys,json; print(json.load(sys.stdin).get("sha",""))' 2>/dev/null || true)
PAYLOAD=$(python3 - "$CONTENT_B64" "$EXISTING_SHA" "$BUILD_NUMBER" "$MANIFEST_BRANCH" <<'PY'
import base64, json, sys
content, sha, build, branch = sys.argv[1:5]
payload = {
    "message": f"ota: publish build {build}",
    "content": content,
    "branch": branch,
}
if sha:
    payload["sha"] = sha
print(json.dumps(payload))
PY
)
api_curl -X PUT "$API/repos/$OWNER/$REPO/contents/stable.json" -d "$PAYLOAD" >/dev/null
log "OTA manifest updated for build $BUILD_NUMBER"
