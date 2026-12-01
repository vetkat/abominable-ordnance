"""tools/wiki.sh syncs wiki/ into the wiki repository, and the workflows
publish it from a release tag only."""
import os
import pathlib
import re
import subprocess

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
    assert 'git archive "$(WIKI_REF)" wiki | tar -x -C build/wiki-src' in makefile
    assert ("tools/wiki.sh git@github.com:vetkat/abominable-ordnance.wiki.git "
            "build/wiki-src/wiki") in makefile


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
