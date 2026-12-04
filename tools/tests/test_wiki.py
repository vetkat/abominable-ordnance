"""tools/wiki.sh syncs wiki/ into the wiki repository, and the workflows
publish it from a release tag only."""
import os
import pathlib
import re
import shutil
import subprocess

import pytest
import yaml

ROOT = pathlib.Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "tools/wiki.sh"
# A git hook exports GIT_DIR and GIT_INDEX_FILE, and the pre-commit hook
# runs these tests. With them, every git call here would act on the
# repository being committed and push to its remote (it did, once). So
# the tests drop every inherited GIT_ variable.
GIT_ENV = {
    **{k: v for k, v in os.environ.items() if not k.startswith("GIT_")},
    "GIT_AUTHOR_NAME": "test", "GIT_AUTHOR_EMAIL": "test@example.invalid",
    "GIT_COMMITTER_NAME": "test", "GIT_COMMITTER_EMAIL": "test@example.invalid",
    # The developer's own git settings stay out too.
    "GIT_CONFIG_GLOBAL": os.devnull,
}


def git(*args, cwd):
    return subprocess.run(["git", *args], cwd=cwd, env=GIT_ENV, check=True,
                          capture_output=True, text=True).stdout


def wiki_repo(tmp_path, pages):
    """A bare wiki repository with these pages, as GitHub keeps it."""
    bare = tmp_path / "remote.wiki.git"
    git("init", "-q", "--bare", "-b", "master", str(bare), cwd=tmp_path)
    work = tmp_path / "seed"
    git("clone", "-q", str(bare), str(work), cwd=tmp_path)
    for name, text in pages.items():
        (work / name).write_text(text, encoding="utf-8")
    git("add", "-A", cwd=work)
    git("commit", "-q", "-m", "seed", cwd=work)
    git("push", "-q", "origin", "HEAD:master", cwd=work)
    return bare


def source(tmp_path, pages):
    src = tmp_path / "wiki"
    src.mkdir()
    for name, text in pages.items():
        (src / name).write_text(text, encoding="utf-8")
    return src


def run(bare, src):
    return subprocess.run(["bash", str(SCRIPT), str(bare), str(src)], env=GIT_ENV,
                          capture_output=True, text=True)


def published(tmp_path, bare):
    out = tmp_path / "check"
    git("clone", "-q", str(bare), str(out), cwd=tmp_path)
    return {p.name: p.read_text(encoding="utf-8") for p in out.glob("*.md")}


def test_the_wiki_gets_the_pages_and_loses_the_removed_ones(tmp_path):
    bare = wiki_repo(tmp_path, {"Home.md": "old", "Gone.md": "gone"})
    src = source(tmp_path, {"Home.md": "new", "Breeding.md": "eggs",
                            "README.md": "maintainer note"})
    done = run(bare, src)
    assert done.returncode == 0, done.stderr
    # README.md is the note about the folder, not a wiki page.
    assert published(tmp_path, bare) == {"Home.md": "new", "Breeding.md": "eggs"}


def pictures(tmp_path, bare):
    out = tmp_path / "check-pictures"
    git("clone", "-q", str(bare), str(out), cwd=tmp_path)
    return {p.name: p.read_bytes() for p in (out / "images").glob("*")}


def test_the_wiki_gets_the_pictures_and_loses_the_removed_ones(tmp_path):
    bare = wiki_repo(tmp_path, {"Home.md": "old"})
    seed = tmp_path / "seed"
    (seed / "images").mkdir()
    (seed / "images/gone.jpg").write_bytes(b"gone")
    (seed / "images/banner.jpg").write_bytes(b"old")
    git("add", "-A", cwd=seed)
    git("commit", "-q", "-m", "pictures", cwd=seed)
    git("push", "-q", "origin", "HEAD:master", cwd=seed)
    src = source(tmp_path, {"Home.md": "new"})
    (src / "images").mkdir()
    (src / "images/banner.jpg").write_bytes(b"\xff\xd8new")
    done = run(bare, src)
    assert done.returncode == 0, done.stderr
    assert pictures(tmp_path, bare) == {"banner.jpg": b"\xff\xd8new"}


def test_a_source_without_pictures_removes_them_from_the_wiki(tmp_path):
    bare = wiki_repo(tmp_path, {"Home.md": "same"})
    seed = tmp_path / "seed"
    (seed / "images").mkdir()
    (seed / "images/gone.jpg").write_bytes(b"gone")
    git("add", "-A", cwd=seed)
    git("commit", "-q", "-m", "pictures", cwd=seed)
    git("push", "-q", "origin", "HEAD:master", cwd=seed)
    done = run(bare, source(tmp_path, {"Home.md": "same"}))
    assert done.returncode == 0, done.stderr
    assert pictures(tmp_path, bare) == {}


def test_each_picture_on_a_wiki_page_is_in_the_pictures_folder():
    # The wiki repository gets only wiki/*.md and wiki/images/, so a
    # picture from another folder would be a broken link there.
    for page in sorted((ROOT / "wiki").glob("*.md")):
        for target in re.findall(r"!\[[^\]]*\]\(([^)]+)\)", page.read_text(encoding="utf-8")):
            assert re.fullmatch(r"images/[A-Za-z0-9._-]+", target), (page.name, target)
            assert (ROOT / "wiki" / target).is_file(), (page.name, target)


def test_an_unchanged_wiki_gets_no_commit(tmp_path):
    bare = wiki_repo(tmp_path, {"Home.md": "same"})
    before = git("rev-parse", "master", cwd=bare)
    done = run(bare, source(tmp_path, {"Home.md": "same", "README.md": "note"}))
    assert done.returncode == 0, done.stderr
    assert "no change" in done.stdout
    assert git("rev-parse", "master", cwd=bare) == before


def test_the_script_ignores_the_git_variables_of_a_hook(tmp_path):
    bare = wiki_repo(tmp_path, {"Home.md": "old"})
    decoy = tmp_path / "decoy"
    git("init", "-q", "-b", "main", str(decoy), cwd=tmp_path)
    (decoy / "file").write_text("x", encoding="utf-8")
    git("add", "file", cwd=decoy)
    git("commit", "-q", "-m", "decoy", cwd=decoy)
    before = git("rev-parse", "HEAD", cwd=decoy)
    env = {**GIT_ENV, "GIT_DIR": str(decoy / ".git"),
           "GIT_INDEX_FILE": str(decoy / ".git/index"), "GIT_WORK_TREE": str(decoy)}
    done = subprocess.run(["bash", str(SCRIPT), str(bare), str(source(tmp_path, {"Home.md": "new"}))],
                          env=env, capture_output=True, text=True)
    assert done.returncode == 0, done.stderr
    assert published(tmp_path, bare) == {"Home.md": "new"}
    assert git("rev-parse", "HEAD", cwd=decoy) == before
    assert git("branch", "--list", cwd=decoy).split() == ["*", "main"]


def test_a_missing_wiki_repository_fails_at_the_clone(tmp_path):
    done = run(tmp_path / "missing.wiki.git", source(tmp_path, {"Home.md": "x"}))
    assert done.returncode != 0
    # git names the repository it cannot clone. A missing script would
    # fail too, but bash would name the script.
    assert "missing.wiki.git" in done.stderr


def test_an_empty_source_folder_leaves_the_wiki_alone(tmp_path):
    bare = wiki_repo(tmp_path, {"Home.md": "keep"})
    done = run(bare, source(tmp_path, {}))
    assert done.returncode != 0
    assert published(tmp_path, bare) == {"Home.md": "keep"}


def test_make_wiki_publishes_a_commit_and_not_the_working_tree():
    makefile = (ROOT / "Makefile").read_text(encoding="utf-8")
    assert "WIKI_REF ?= $(shell git describe --tags --abbrev=0 --match 'v*')" in makefile
    assert ("tools/wiki.sh git@github.com:vetkat/abominable-ordnance.wiki.git "
            "build/wiki-src/wiki") in makefile


# The fake git answers git describe with a tag and notes the call. For
# git archive it logs its arguments, one on each line, and writes an
# empty archive.
FAKE_GIT = """#!/bin/sh
case "$1" in
  describe) touch describe.log; echo v9.9.9 ;;
  archive) printf '%s\\n' "$@" > archive.log; tar -c -T /dev/null ;;
esac
"""


def make_with_a_fake_git(tmp_path, args, env=None):
    """Run make on a copy of the Makefile, with a fake git and a
    tools/wiki.sh that does nothing."""
    for name, text in (("bin/git", FAKE_GIT), ("tools/wiki.sh", "#!/bin/sh\n")):
        path = tmp_path / name
        path.parent.mkdir()
        path.write_text(text, encoding="utf-8")
        path.chmod(0o755)
    shutil.copy(ROOT / "Makefile", tmp_path)
    (tmp_path / ".factorio-version").write_text("2.1.0\n", encoding="utf-8")
    # The flags of a make that runs these tests stay out, and so does a
    # WIKI_REF that the developer has set.
    clean = {k: v for k, v in GIT_ENV.items()
             if k not in ("MAKEFLAGS", "MFLAGS", "MAKELEVEL", "WIKI_REF")}
    clean["PATH"] = f"{tmp_path / 'bin'}{os.pathsep}{clean['PATH']}"
    subprocess.run(["make", *args], cwd=tmp_path, env=clean | (env or {}), check=True,
                   capture_output=True, text=True)


def archived(tmp_path):
    """The arguments that make wiki gave to git archive."""
    return (tmp_path / "archive.log").read_text(encoding="utf-8").splitlines()


def test_make_wiki_takes_the_latest_release_tag_without_a_ref(tmp_path):
    make_with_a_fake_git(tmp_path, ["wiki"])
    assert archived(tmp_path) == ["archive", "--end-of-options", "v9.9.9", "wiki"]


def test_only_make_wiki_asks_git_for_the_tag(tmp_path):
    # git describe fails in a clone without tags, such as CI's.
    make_with_a_fake_git(tmp_path, ["setup"])
    assert not (tmp_path / "describe.log").exists()


@pytest.mark.parametrize("ref", ['x"; touch INJECTED; echo "', "x'; touch INJECTED; echo '",
                                 "x; touch INJECTED", "`touch INJECTED`", "$(touch INJECTED)"])
def test_make_wiki_gives_the_ref_to_git_as_one_word(tmp_path, ref):
    # The shell of the recipe must not read WIKI_REF as code, and git
    # gets the ref as typed.
    make_with_a_fake_git(tmp_path, ["WIKI_REF=" + ref, "wiki"])
    assert archived(tmp_path) == ["archive", "--end-of-options", ref, "wiki"]
    assert not (tmp_path / "INJECTED").exists()


def test_make_does_not_expand_a_ref_from_the_environment(tmp_path):
    ref = "$(shell touch INJECTED)"
    make_with_a_fake_git(tmp_path, ["wiki"], {"WIKI_REF": ref})
    assert archived(tmp_path) == ["archive", "--end-of-options", ref, "wiki"]
    assert not (tmp_path / "INJECTED").exists()


def test_git_does_not_read_a_ref_as_an_option(tmp_path):
    # git archive --output=Makefile would empty that file.
    ref = "--output=Makefile"
    make_with_a_fake_git(tmp_path, ["WIKI_REF=" + ref, "wiki"])
    assert archived(tmp_path)[1:3] == ["--end-of-options", ref]


def workflow(name):
    return yaml.safe_load((ROOT / ".github/workflows" / name).read_text(encoding="utf-8"))


def test_the_wiki_workflow_publishes_from_a_release_tag_only():
    wf = workflow("wiki.yml")
    # yaml reads the key "on" as True. A manual run on a tag would publish
    # that tag's old pages, and a run on a branch unreleased ones.
    assert set(wf[True]) == {"workflow_call"}
    job = wf["jobs"]["publish"]
    assert job["if"] == "startsWith(github.ref, 'refs/tags/v')"
    assert job["steps"][0]["with"]["persist-credentials"] is False
    run_text = job["steps"][1]["run"]
    # gh hands git the token, so it never sits in a URL or an argument.
    assert "gh auth setup-git" in run_text
    assert "${{" not in run_text


def test_a_release_publishes_the_wiki_after_the_github_release():
    wiki = workflow("release.yml")["jobs"]["wiki"]
    assert wiki["needs"] == ["release", "publish"]
    assert wiki["uses"] == "./.github/workflows/wiki.yml"
    assert wiki["permissions"] == {"contents": "write"}


SSH_LIMITS = "-o ConnectTimeout=30 -o ServerAliveInterval=10 -o ServerAliveCountMax=3"
# The fake ssh logs its arguments and runs the command for the other
# side here, so a clone and a push over an ssh URL work without a network.
# git asks a program that is not named ssh for its settings with -G, to
# learn if it is OpenSSH. The fake says yes and does not log that.
FAKE_SSH = """#!/bin/sh
for arg; do [ "$arg" = -G ] && exit 0; done
echo "$0 $*" >> "{log}"
for last; do :; done
eval "$last"
"""


def fake_ssh(tmp_path, name="ssh"):
    bin_dir = tmp_path / "bin"
    bin_dir.mkdir(exist_ok=True)
    log = tmp_path / "ssh.log"
    ssh = bin_dir / name
    ssh.write_text(FAKE_SSH.format(log=log), encoding="utf-8")
    ssh.chmod(0o755)
    return {**GIT_ENV, "PATH": f"{bin_dir}:{os.environ['PATH']}"}, log, ssh


def run_over_ssh(tmp_path, bare, env):
    src = source(tmp_path, {"Home.md": "new"})
    return subprocess.run(["bash", str(SCRIPT), f"git@example.invalid:{bare}", str(src)],
                          env=env, cwd=tmp_path, capture_output=True, text=True, timeout=60)


def test_ssh_gets_its_limits_for_the_clone_and_for_the_push(tmp_path):
    # A push once waited on its ssh connection for minutes and printed
    # nothing.
    bare = wiki_repo(tmp_path, {"Home.md": "old"})
    env, log, _ = fake_ssh(tmp_path)
    done = run_over_ssh(tmp_path, bare, env)
    assert done.returncode == 0, done.stderr
    assert published(tmp_path, bare) == {"Home.md": "new"}
    calls = log.read_text(encoding="utf-8").splitlines()
    assert ["git-upload-pack" in c for c in calls] == [True, False]
    assert ["git-receive-pack" in c for c in calls] == [False, True]
    assert all(SSH_LIMITS in c for c in calls)


def test_the_limits_go_on_the_ssh_command_from_the_git_settings(tmp_path):
    bare = wiki_repo(tmp_path, {"Home.md": "old"})
    env, log, ssh = fake_ssh(tmp_path, name="my-ssh")
    settings = tmp_path / "gitconfig"
    settings.write_text(f"[core]\n\tsshCommand = {ssh} -4\n", encoding="utf-8")
    done = run_over_ssh(tmp_path, bare, {**env, "GIT_CONFIG_GLOBAL": str(settings)})
    assert done.returncode == 0, done.stderr
    calls = log.read_text(encoding="utf-8").splitlines()
    assert len(calls) == 2 and all(f"{ssh} -4 {SSH_LIMITS}" in c for c in calls)


def test_a_program_in_GIT_SSH_keeps_its_own_arguments(tmp_path):
    bare = wiki_repo(tmp_path, {"Home.md": "old"})
    env, log, ssh = fake_ssh(tmp_path, name="wrapper")
    done = run_over_ssh(tmp_path, bare, {**env, "GIT_SSH": str(ssh)})
    assert done.returncode == 0, done.stderr
    calls = log.read_text(encoding="utf-8").splitlines()
    assert len(calls) == 2 and not any("ConnectTimeout" in c for c in calls)


def test_a_slow_https_transfer_has_a_limit_at_the_clone_and_at_the_push(tmp_path):
    bare = wiki_repo(tmp_path, {"Home.md": "old"})
    bin_dir = tmp_path / "bin"
    bin_dir.mkdir()
    log = tmp_path / "git.log"
    real = shutil.which("git")
    (bin_dir / "git").write_text(
        f'#!/bin/sh\necho "$*" >> "{log}"\nexec "{real}" "$@"\n', encoding="utf-8")
    (bin_dir / "git").chmod(0o755)
    env = {**GIT_ENV, "PATH": f"{bin_dir}:{os.environ['PATH']}"}
    done = subprocess.run(["bash", str(SCRIPT), str(bare), str(source(tmp_path, {"Home.md": "new"}))],
                          env=env, capture_output=True, text=True)
    assert done.returncode == 0, done.stderr
    limits = "-c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 "
    calls = log.read_text(encoding="utf-8").splitlines()
    assert [c for c in calls if " clone " in f" {c} " or c.endswith("push -q")] == [
        c for c in calls if c.startswith(limits)]
    assert len([c for c in calls if c.startswith(limits)]) == 2
