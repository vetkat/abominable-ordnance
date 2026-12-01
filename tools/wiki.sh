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

# A connection to the wiki repository can fail to open, or open and then
# go quiet. Without a limit, git waits for minutes and prints nothing. So
# ssh gives up after about 30 seconds without an answer, and an HTTPS
# transfer after 30 seconds under 1000 bytes a second. The limits are
# those of ssh and git themselves: a timeout command around git would
# take the terminal away from a passphrase question and from Ctrl+C.
# The HTTPS limit also counts the time that the server takes to answer a
# push. If it stops a push that did reach the wiki, the next run prints
# "wiki: no change". GIT_SSH names a program that may not take ssh's
# options. So when git would use it, the script leaves ssh alone.
ssh=${GIT_SSH_COMMAND:-$(git config core.sshCommand || true)}
if [ -n "$ssh" ] || [ -z "${GIT_SSH:-}" ]; then
  export GIT_SSH_COMMAND="${ssh:-ssh} -o ConnectTimeout=30 -o ServerAliveInterval=10 -o ServerAliveCountMax=3"
fi
remote() {
  git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 "$@"
}

remote clone -q "$url" "$tmp/wiki"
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
remote push -q
echo "wiki: published"
