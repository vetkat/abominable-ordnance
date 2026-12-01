# Wiki source

These pages are the source for the
[GitHub wiki](https://github.com/vetkat/abominable-ordnance/wiki). The
wiki is a separate git repository, so the pages live here and get the
same checks and reviews as the rest of the documentation.

Each release publishes them from its tag (`.github/workflows/wiki.yml`),
so the wiki matches the version that players can download. To publish
the latest release tag by hand, run:

```bash
make wiki
```

After a `git fetch`, `make wiki WIKI_REF=origin/main` publishes the
pages on `main`, unreleased features included. `tools/wiki.sh` clones
the wiki repository, replaces its pages and pushes. GitHub creates the
wiki repository only after someone makes its first page in the browser.

Edit the pages here, not in the browser: the next publish overwrites a
change made in the browser. This file stays out of the wiki.

Pages link to each other without `.md`, as the GitHub wiki expects.

The wiki repository gets only the pages and `images/`, so a page can
show only a picture from `images/`. The two pictures there are smaller
JPEG copies of the pictures in `art/portal/`. `art/README.md` has the
command that makes them.
