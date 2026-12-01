#!/usr/bin/env bash
# Publishes the pages in a folder to the GitHub wiki, which is a separate
# git repository.
#   tools/wiki.sh <wiki repository URL> <source folder>
# It syncs the .md pages and the pictures in images/: a page or a picture
# deleted from the folder goes from the wiki too. Other files in the wiki
# stay. README.md is the note about the folder, so it stays out of the
# wiki. GitHub creates the wiki repository
# only after someone makes its first page in the browser.
set -euo pipefail
# A git hook exports these. They would point every git call below at the
# repository that runs the hook, not at the wiki clone.
unset GIT_DIR GIT_COMMON_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_PREFIX

url=${1:?usage: tools/wiki.sh <wiki repository URL> <source folder>}
src=${2:?usage: tools/wiki.sh <wiki repository URL> <source folder>}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

git clone -q "$url" "$tmp/wiki"
rm -f "$tmp/wiki/"*.md
cp "$src"/*.md "$tmp/wiki/"
rm -f "$tmp/wiki/README.md"
rm -rf "$tmp/wiki/images"
if [ -d "$src/images" ]; then
  cp -R "$src/images" "$tmp/wiki/images"
fi
cd "$tmp/wiki"
git add -A
if git diff --cached --quiet; then
  echo "wiki: no change"
  exit 0
fi
git commit -q -m "Update the wiki from wiki/"
git push -q
echo "wiki: published"
