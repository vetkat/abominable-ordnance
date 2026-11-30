#!/bin/sh
# Upload the built mod zip to the Factorio mod portal as a new release.
#
#   FACTORIO_API_KEY=... sh tools/publish_mod.sh build/<name>_<version>.zip
#   FACTORIO_API_KEY=... sh tools/publish_mod.sh --check
#
# release.yml runs this for a tag on main, after every check. Nobody can
# withdraw a portal release. The key needs the "ModPortal: Upload Mods"
# permission, which you set at https://factorio.com/profile.
#
# The upload has two calls (https://wiki.factorio.com/Mod_upload_API):
#   1. init_upload takes the key and the mod's name, and gives a URL that
#      works once.
#   2. The zip goes to that URL, without the key.
# --check makes only the first call. It proves that the key can upload,
# and it publishes nothing.
set -e

[ $# -eq 1 ] || { echo "usage: publish_mod.sh <zip>|--check" >&2; exit 2; }
ZIP=$1
[ -n "$FACTORIO_API_KEY" ] || { echo "FACTORIO_API_KEY is not set" >&2; exit 2; }
MOD=$(python3 -c "import json;print(json.load(open('info.json'))['name'])")

# The key goes to curl on standard input, so no process list shows it.
init_upload() {
  printf 'Authorization: Bearer %s' "$FACTORIO_API_KEY" | curl -sS -X POST \
    --proto =https --max-time 60 -H @- --form-string "mod=$MOD" \
    https://mods.factorio.com/api/v2/mods/releases/init_upload
}

if [ "$ZIP" = --check ]; then
  INIT=$(init_upload)
  printf '%s' "$INIT" | python3 -m tools.portal check
  exit
fi

# The zip must be the build of this commit's version.
VERSION=$(python3 -c "import json;print(json.load(open('info.json'))['version'])")
WANT="${MOD}_$VERSION.zip"
[ "$(basename "$ZIP")" = "$WANT" ] || { echo "the zip must be $WANT, not $ZIP" >&2; exit 2; }
[ -f "$ZIP" ] || { echo "no such file: $ZIP" >&2; exit 2; }

INIT=$(init_upload)
# The URL is a secret that works once, so it never goes to the log.
URL=$(printf '%s' "$INIT" | python3 -m tools.portal init)
echo "uploading $MOD $VERSION to the mod portal"
# The quotes keep curl from reading a comma or a semicolon in the path.
curl -sS -X POST --globoff --proto =https --max-time 300 \
  -F "file=@\"$ZIP\"" "$URL" | python3 -m tools.portal uploaded
