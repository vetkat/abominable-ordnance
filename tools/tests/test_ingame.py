"""tools/ingame.sh downloads the headless server once and keeps it.

The tests run the script with a fake curl and a fake npx on PATH, so
nothing leaves the machine and no game starts.
"""
import os
import pathlib
import shutil
import subprocess

import pytest

ROOT = pathlib.Path(__file__).resolve().parents[2]
VERSION = (ROOT / ".factorio-version").read_text(encoding="utf-8").strip()
# The fake curl logs its arguments and writes a small server archive to
# the file after -o, or to standard output without -o.
FAKE_CURL = """#!/bin/sh
echo "$*" >> "{log}"
out=-
while [ $# -gt 0 ]; do
  [ "$1" = -o ] && out=$2
  shift
done
work=$(mktemp -d)
mkdir -p "$work/factorio/bin/x64"
printf '#!/bin/sh\\n' > "$work/factorio/bin/x64/factorio"
chmod +x "$work/factorio/bin/x64/factorio"
if [ "$out" = - ]; then tar -cJ -C "$work" factorio; else tar -cJf "$out" -C "$work" factorio; fi
rm -rf "$work"
"""

pytestmark = pytest.mark.skipif(shutil.which("xz") is None, reason="xz is needed")


def run_ingame(tmp_path, mode="base"):
    bin_dir = tmp_path / "bin"
    bin_dir.mkdir()
    log = tmp_path / "curl.log"
    fake_npx = f'#!/bin/sh\necho "$*" >> "{tmp_path / "npx.log"}"\n'
    for name, text in (("curl", FAKE_CURL.format(log=log)), ("npx", fake_npx)):
        (bin_dir / name).write_text(text, encoding="utf-8")
        (bin_dir / name).chmod(0o755)
    cache = tmp_path / "cache"
    env = {**os.environ, "PATH": f"{bin_dir}:{os.environ['PATH']}", "FACTORIO_CACHE": str(cache)}
    done = subprocess.run(["bash", str(ROOT / "tools/ingame.sh"), mode], env=env,
                          capture_output=True, text=True, timeout=60)
    return done, log, cache


def test_the_server_download_tries_again_and_goes_to_a_file(tmp_path):
    # A second try into a pipe would send the start of the archive twice,
    # so the download goes to a file first.
    done, log, cache = run_ingame(tmp_path)
    assert done.returncode == 0, done.stderr
    [call] = log.read_text(encoding="utf-8").splitlines()
    assert "--retry 5 --retry-all-errors" in call and " -o " in call
    assert call.endswith(f"https://www.factorio.com/get-download/{VERSION}/headless/linux64")


def test_the_cache_keeps_the_server_and_nothing_else(tmp_path):
    done, _, cache = run_ingame(tmp_path)
    assert done.returncode == 0, done.stderr
    assert os.access(cache / f"factorio-{VERSION}/bin/x64/factorio", os.X_OK)
    assert [p.name for p in cache.iterdir()] == [f"factorio-{VERSION}"]


def test_an_empty_mode_runs_the_base_game_and_then_space_age(tmp_path):
    # make ingame without MODE gives the script one empty argument.
    done, _, _ = run_ingame(tmp_path, mode="")
    assert done.returncode == 0, done.stderr
    runs = (tmp_path / "npx.log").read_text(encoding="utf-8").splitlines()
    assert [run.partition(" --forbid-only ")[2] for run in runs] == [
        "--tag-blacklist space-age", "--mods space-age --tag-blacklist base"]
