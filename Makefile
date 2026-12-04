# Each CI job calls one of these targets, so a check works the same way
# on the maintainer's machine and in CI. The spec is
# docs/superpowers/specs/2026-11-12-repo-and-ci-design.md.

# On Arch, lua52-busted installs busted outside PATH. Use a busted on PATH
# if there is one (CI). If not, use the Arch rock path.
LUA         := lua5.2
ARCH_BUSTED := $(lastword $(wildcard /usr/lib/luarocks/rocks-5.2/busted/*/bin/busted))
BUSTED      := $(shell command -v busted 2>/dev/null)
ifeq ($(BUSTED),)
  RUN_BUSTED := $(LUA) $(ARCH_BUSTED) --lua=$(LUA)
else
  RUN_BUSTED := $(BUSTED)
endif

# StyLua comes from npm, so the maintainer and CI use the same version.
STYLUA := node_modules/.bin/stylua

# The Factorio API for the pinned version, and the LuaLS type library
# that FMTK builds from it. Make rebuilds it when .factorio-version or
# package-lock.json (and so FMTK) changes. The spec is
# docs/superpowers/specs/2026-11-13-lua-tooling-design.md.
API      := .factorio-api
FACTORIO := $(shell tr -d '[:space:]' < .factorio-version)
DOCS     := https://lua-api.factorio.com/$(FACTORIO)
# curl tries a failed download again, five times in about 30 seconds.
# The tests of this recipe set RETRY to nothing, so a download that
# fails on purpose fails at once.
RETRY    := --retry 5 --retry-all-errors
FMTK     := node_modules/.bin/fmtk

# Lua modules that luarocks installed for this user, such as luacov. The
# _5_2 names reach Lua 5.2 only. Arch's luacheck runs on Lua 5.4 and must
# not load 5.2 modules.
ifneq ($(shell command -v luarocks 2>/dev/null),)
  export LUA_PATH_5_2  := $(shell luarocks --lua-version 5.2 path --lr-path);;
  export LUA_CPATH_5_2 := $(shell luarocks --lua-version 5.2 path --lr-cpath);;
  export PATH          := $(HOME)/.luarocks/bin:$(PATH)
endif

MARKDOWN = $(shell git ls-files '*.md')
# luacheck and StyLua read only the Lua files that git tracks, so a
# scratch folder in the working tree cannot fail a commit. Stage a new
# file before you check it, and stage a deletion too: a tracked file
# that is gone fails the check. .luacheckrc and .styluaignore still
# exclude the tracked files that are wrong on purpose. LuaLS takes no
# file list, so it still reads every Lua file that git does not ignore.
LUA_FILES = $(shell git ls-files '*.lua')

.PHONY: setup fast check text lua coverage tools gates format ingame stamp package api wiki
.PHONY: text-mdl text-check text-links lua-luacheck lua-format lua-types lua-unit
.PHONY: tools-tests tools-version

## once, after a clone: turn on the git hook
setup:
	git config core.hooksPath .githooks

## every commit (the git hook). Each step of text, lua and tools is a
## target of its own. The steps share no files, so they all run at the
## same time. The API folder comes first: a test of make tools reads it,
## and make lua must not rebuild it in the meantime.
fast: $(API)/stamp
	$(MAKE) --no-print-directory -j --output-sync=target text lua tools

## before a PR. The parts run one after the other, also under make -j,
## so fast and coverage do not run the unit tests at the same time.
check:
	$(MAKE) --no-print-directory fast
	$(MAKE) --no-print-directory gates
	$(MAKE) --no-print-directory coverage
	$(MAKE) --no-print-directory ingame

## Without -j, a part runs its steps in the order of its list.
text: text-mdl text-check text-links

text-mdl:
	mdl $(MARKDOWN)

text-check:
	python3 -m tools.text_check

text-links:
	lychee --offline --no-progress $(MARKDOWN)

# The recipe deletes the old folder first, so no class from an old
# version stays. It writes the stamp last, so a run that stops part way
# starts again next time.
$(API)/stamp: .factorio-version package-lock.json
	@test -x $(FMTK) || \
	  { echo "fmtk is missing: run \`npm ci\`, then try again"; exit 1; }
	rm -rf $(API)
	mkdir $(API)
	curl -fsSL $(RETRY) -o $(API)/runtime-api.json $(DOCS)/runtime-api.json
	curl -fsSL $(RETRY) -o $(API)/prototype-api.json $(DOCS)/prototype-api.json
	$(FMTK) docs -d $(API)/runtime-api.json -p $(API)/prototype-api.json $(API)
	echo "factorio $(FACTORIO)" > $@

lua: lua-luacheck lua-format lua-types lua-unit

lua-luacheck:
	luacheck -- $(LUA_FILES)

lua-format:
	$(STYLUA) --check --respect-ignores -- $(LUA_FILES)

lua-types: $(API)/stamp
	mkdir -p build
	python3 -m tools.luals_config .luarc.json build/luarc.check.json
	lua-language-server --check . --checklevel=Warning --configpath build/luarc.check.json --logpath build/luals

lua-unit:
	$(RUN_BUSTED)

## the unit tests again with coverage, and the coverage floor. The line
## hook of luacov makes the tests about 25 times slower, so the git hook
## does not run this. CI's lua job does.
coverage:
	mkdir -p build
	$(RUN_BUSTED) --coverage
	luacov
	python3 -m tools.coverage_floor build/luacov.report.out

## rewrites the Lua files in the repository's format
format:
	$(STYLUA) --respect-ignores -- $(LUA_FILES)

tools: tools-tests tools-version

## pytest-xdist gives pytest the option -n, which runs the tests on all
## cores.
tools-tests:
	@python3 -c "import xdist" 2>/dev/null || \
	  { echo "pytest-xdist is missing: install python-pytest-xdist (Arch) or run \`pip install pytest-xdist\`, then try again"; exit 1; }
	python3 -m pytest -n auto -m "not gates"

tools-version:
	python3 -m tools.check_version

## the gate tests that need LuaLS, StyLua and the API folder
gates: $(API)/stamp
	python3 -m pytest -m gates

## MODE=base or MODE=space-age runs one mode; empty runs both. The
## recipe reads the mode from the environment, so the shell never parses
## it. The script gets MODE as typed: $(value) stops make from expanding
## it here. Make still expands a variable on its own command line.
ingame: export INGAME_MODE := $(value MODE)
ingame:
	tools/ingame.sh "$$INGAME_MODE"

## one API entry, for example: make api NAME=LuaSurface.create_entity
## The recipe reads the name from the environment, so the shell never parses
## it. Only a NAME on the command line counts: an ambient one (WSL sets
## NAME) is ignored. Make expands NAME, so write $$ for a $.
api: export API_NAME := $(if $(filter command line,$(origin NAME)),$(NAME))
api: $(API)/stamp
	@python3 -m tools.api "$$API_NAME"

## after /ste80-humanizer and /simplify: lets the Claude Code hook pass
stamp:
	python3 -m tools.review_stamp stamp

package:
	python3 -m tools.package

## Publishes wiki/ to the GitHub wiki by hand, from a commit and not from
## the working tree. A release publishes it too (wiki.yml). The default is
## the latest release tag. WIKI_REF=origin/main publishes unreleased pages.
## The recipe reads the ref from the environment, so the shell never
## parses it, and git does not read it as an option. Git gets a WIKI_REF
## from the command line or the environment as typed: only the default
## below is make code. Make still expands a variable on its own command
## line. WIKI_SOURCE is a recursive variable, so only this target asks
## git for the tag.
WIKI_REF ?= $(shell git describe --tags --abbrev=0 --match 'v*')
wiki: export WIKI_SOURCE = $(if $(filter file,$(origin WIKI_REF)),$(WIKI_REF),$(value WIKI_REF))
wiki:
	rm -rf build/wiki-src && mkdir -p build/wiki-src
	git archive --end-of-options "$$WIKI_SOURCE" wiki | tar -x -C build/wiki-src
	tools/wiki.sh git@github.com:vetkat/abominable-ordnance.wiki.git build/wiki-src/wiki
