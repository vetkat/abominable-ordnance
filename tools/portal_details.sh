#!/bin/sh
# Send mod-description-long.md to the mod portal as the long description,
# and the description in info.json as the summary. Factorio shows the
# summary in its list of mods to download.
#
#   FACTORIO_API_KEY=... sh tools/portal_details.sh
#
# .github/workflows/description.yml runs this when the file changes on
# main. The key needs the "ModPortal: Edit Mods" permission, which you set
# at https://factorio.com/profile. The Factorio wiki describes the API at
# https://wiki.factorio.com/Mod_details_API.
set -e

[ -n "$FACTORIO_API_KEY" ] || { echo "FACTORIO_API_KEY is not set" >&2; exit 2; }
MOD=$(python3 -c "import json;print(json.load(open('info.json'))['name'])")
SUMMARY=$(python3 -c "import json;print(json.load(open('info.json'))['description'])")
echo "sending mod-description-long.md to the portal page of $MOD"

# curl reads a -F value from the file when the value starts with <. The
# summary comes from info.json, so it goes as a plain string.
curl -sS -X POST \
  -H "Authorization: Bearer $FACTORIO_API_KEY" \
  --form-string "mod=$MOD" \
  --form-string "summary=$SUMMARY" \
  -F "description=<mod-description-long.md" \
  https://mods.factorio.com/api/v2/mods/edit_details | python3 -m tools.portal
