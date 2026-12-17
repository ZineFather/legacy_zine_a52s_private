#!/usr/bin/env bash
#
# Publish a built ZineROM ZIP as an OTA update:
#   1. Splits the ROM ZIP into GitHub-release-safe parts (< 2 GB each).
#   2. Creates a GitHub release and uploads the parts.
#   3. Writes stable.json to the ota-manifest branch for the in-ROM updater.
#
# Required environment:
#   ZIP_PATH            Path to the built ROM ZIP
#   GITHUB_TOKEN        Token with contents:write (GH_TOKEN is also accepted)
#   GITHUB_REPOSITORY   owner/repo
#   GITHUB_RUN_NUMBER   Build number (also stored as ro.zinerom.build in the ROM)
#   GITHUB_SHA          Commit SHA of the build
#

set -euo pipefail

log() { printf '[publish-ota] %s\n' "$*"; }

ZIP_PATH="${ZIP_PATH:-}"
TOKEN="${GITHUB_TOKEN:-${GH_TOKEN:-}}"
REPO="${GITHUB_REPOSITORY:-}"
BUILD_NUMBER="${GITHUB_RUN_NUMBER:-${ZINEROM_BUILD_NUMBER:-}}"
COMMIT_SHA="${GITHUB_SHA:-}"
MANIFEST_BRANCH="${OTA_MANIFEST_BRANCH:-ota-manifest}"
PART_SIZE="${OTA_PART_SIZE:-1800M}"

if [ -z "$ZIP_PATH" ] || [ ! -s "$ZIP_PATH" ]; then
    echo "ZIP_PATH is missing or empty" >&2
    exit 1
fi
if [ -z "$TOKEN" ]; then
    echo "GITHUB_TOKEN is missing" >&2
    exit 1
fi
if [ -z "$REPO" ] || [ -z "$BUILD_NUMBER" ]; then
    echo "GITHUB_REPOSITORY or GITHUB_RUN_NUMBER is missing" >&2
    exit 1
fi

API="https://api.github.com/repos/$REPO"
UPLOAD_API="https://uploads.github.com/repos/$REPO"
TAG="zinerom-ota-${BUILD_NUMBER}"
TITLE="ZineROM OneUI 7 A52s — OTA build ${BUILD_NUMBER}"
ZIP_NAME="$(basename "$ZIP_PATH")"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

api_curl() {
    curl --fail --silent --show-error \
        -H "Authorization: Bearer $TOKEN" \
        -H "Accept: application/vnd.github+json" \
        -H "X-GitHub-Api-Version: 2022-11-28" \
        "$@"
}

log "Splitting $ZIP_NAME (part size $PART_SIZE)"
split -b "$PART_SIZE" -d -a 2 --numeric-suffixes=0 "$ZIP_PATH" "$WORK_DIR/part-"
ls -l "$WORK_DIR"

log "Creating release $TAG"
# Replace an existing release with the same tag (workflow re-run safety).
EXISTING_ID="$(api_curl "$API/releases/tags/$TAG" 2>/dev/null | python3 -c 'import sys,json
try:
    print(json.load(sys.stdin).get("id",""))
except Exception:
    print("")')"
if [ -n "$EXISTING_ID" ]; then
    log "Deleting existing release id $EXISTING_ID for tag $TAG"
    api_curl -X DELETE "$API/releases/$EXISTING_ID" >/dev/null
fi

RELEASE_BODY="$(printf 'ZineROM OneUI 7 for Galaxy A52s 5G (SM-A528B / a52sxq)\n\nBuild: %s\n\nThis release holds the OTA update parts for the in-ROM updater. Download all parts if installing manually.' "$BUILD_NUMBER")"
RELEASE_JSON="$WORK_DIR/release.json"
python3 - "$RELEASE_JSON" "$TAG" "$TITLE" "$RELEASE_BODY" "${COMMIT_SHA:-}" <<'PY'
import json, sys
out, tag, title, body, sha = sys.argv[1:6]
payload = {
    "tag_name": tag,
    "name": title,
    "body": body,
    "prerelease": False,
    "draft": False,
}
if sha:
    payload["target_commitish"] = sha
with open(out, "w", encoding="utf-8") as f:
    json.dump(payload, f)
PY
RELEASE_RESPONSE="$(api_curl -X POST "$API/releases" \
    -H "Content-Type: application/json" \
    --data-binary "@$RELEASE_JSON")"
RELEASE_ID="$(printf '%s' "$RELEASE_RESPONSE" | python3 -c 'import sys,json; print(json.load(sys.stdin)["id"])')"
log "Release id: $RELEASE_ID"

PARTS_JSON="$WORK_DIR/parts.jsonl"
: > "$PARTS_JSON"
for part in "$WORK_DIR"/part-*; do
    part_name="$(basename "$part")"
    part_size="$(stat -c %s "$part")"
    part_sha="$(sha256sum "$part" | cut -d ' ' -f 1)"
    log "Uploading $part_name ($part_size bytes)"
    UPLOAD_RESPONSE="$WORK_DIR/upload.json"
    for attempt in 1 2 3; do
        if curl --fail --silent --show-error \
            --retry 3 --retry-delay 10 --retry-all-errors \
            -X POST "$UPLOAD_API/releases/$RELEASE_ID/assets?name=$part_name" \
            -H "Authorization: Bearer $TOKEN" \
            -H "Accept: application/vnd.github+json" \
            -H "Content-Type: application/octet-stream" \
            --data-binary "@$part" \
            --output "$UPLOAD_RESPONSE"; then
            break
        fi
        if [ "$attempt" = "3" ]; then
            echo "Failed to upload $part_name" >&2
            exit 1
        fi
        sleep $((attempt * 15))
    done
    DOWNLOAD_URL="$(python3 -c 'import sys,json; print(json.load(open(sys.argv[1]))["browser_download_url"])' "$UPLOAD_RESPONSE")"
    python3 - "$PARTS_JSON" "$part_name" "$DOWNLOAD_URL" "$part_size" "$part_sha" <<'PY'
import json, sys
out, name, url, size, sha = sys.argv[1:6]
with open(out, "a", encoding="utf-8") as f:
    f.write(json.dumps({"name": name, "url": url, "size": int(size), "sha256": sha}) + "\n")
PY
    rm -f "$part"
done

ZIP_SIZE="$(stat -c %s "$ZIP_PATH")"
ZIP_SHA="$(sha256sum "$ZIP_PATH" | cut -d ' ' -f 1)"
BUILD_DATE="$(date -u +%Y-%m-%d)"
MANIFEST_FILE="$WORK_DIR/stable.json"
python3 - "$MANIFEST_FILE" "$PARTS_JSON" "$BUILD_NUMBER" "$BUILD_DATE" "$ZIP_NAME" "$ZIP_SIZE" "$ZIP_SHA" "$TAG" <<'PY'
import json, sys
out, parts_path, build, date, filename, size, sha, tag = sys.argv[1:9]
parts = []
with open(parts_path, encoding="utf-8") as f:
    for line in f:
        line = line.strip()
        if line:
            parts.append(json.loads(line))
manifest = {
    "schema": 1,
    "version": build,
    "build_date": date,
    "name": "ZineROM OneUI 7",
    "filename": filename,
    "size": int(size),
    "sha256": sha,
    "changelog": "ZineROM OneUI 7 build " + build,
    "release_tag": tag,
    "release_url": "https://github.com/%s/releases/tag/%s" % (__import__("os").environ.get("GITHUB_REPOSITORY", ""), tag),
    "parts": parts,
}
with open(out, "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=2)
    f.write("\n")
PY
cat "$MANIFEST_FILE"

log "Updating $MANIFEST_BRANCH branch manifest"
DEFAULT_BRANCH="$(api_curl "$API" | python3 -c 'import sys,json; print(json.load(sys.stdin)["default_branch"])')"
if ! api_curl "$API/git/ref/heads/$MANIFEST_BRANCH" >/dev/null 2>&1; then
    BASE_SHA="$(api_curl "$API/git/ref/heads/$DEFAULT_BRANCH" | python3 -c 'import sys,json; print(json.load(sys.stdin)["object"]["sha"])')"
    api_curl -X POST "$API/git/refs" \
        -H "Content-Type: application/json" \
        --data-binary "{\"ref\":\"refs/heads/$MANIFEST_BRANCH\",\"sha\":\"$BASE_SHA\"}" >/dev/null
    log "Created branch $MANIFEST_BRANCH"
fi

CONTENT_SHA="$(api_curl "$API/contents/stable.json?ref=$MANIFEST_BRANCH" 2>/dev/null | python3 -c 'import sys,json
try:
    print(json.load(sys.stdin).get("sha",""))
except Exception:
    print("")')"
CONTENT_B64="$(base64 -w0 "$MANIFEST_FILE")"
UPDATE_PAYLOAD="$WORK_DIR/update.json"
python3 - "$UPDATE_PAYLOAD" "$CONTENT_B64" "$CONTENT_SHA" "$MANIFEST_BRANCH" "$BUILD_NUMBER" <<'PY'
import json, sys
out, content, sha, branch, build = sys.argv[1:6]
payload = {
    "message": "ota: publish build " + build,
    "content": content,
    "branch": branch,
}
if sha:
    payload["sha"] = sha
with open(out, "w", encoding="utf-8") as f:
    json.dump(payload, f)
PY
api_curl -X PUT "$API/contents/stable.json" \
    -H "Content-Type: application/json" \
    --data-binary "@$UPDATE_PAYLOAD" >/dev/null
log "OTA manifest updated for build $BUILD_NUMBER"
