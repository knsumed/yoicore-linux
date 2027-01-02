# yoiCore-linux: developer entry points (test plan §1, §7).
#   make test      L1: unit tests (installer, pipeline, tools)
#   make lint      L2: shellcheck, bash -n on ebuilds/eclasses, repository layout
#   make check     test + lint
#   make pkgcheck  J2.3 gate: pkgcheck over ::yoicore (needs pkgcheck, bash >= 5.3)
#   make selftest  QEMU harness self-test with a fake ISO
#                  (KERNEL=vmlinuz FW_CFG_KO=qemu_fw_cfg.ko or "builtin")

PYTHON  ?= python3
REPO    := repo/yoicore
# bootstrap/lfs/<version>/*.sh are the LFS book's commands, kept verbatim:
# syntax-checked only, not shellcheck'ed.
SCRIPTS := $(shell find bootstrap pipeline tests tools -name '*.sh' -not -path 'bootstrap/lfs/*')
LFS_STEPS := $(shell find bootstrap/lfs -name '*.sh')

.PHONY: check test test-yoi2 lint lint-shell lint-ebuilds lint-layout lint-dist pkgcheck selftest

check: test lint

test:
	cd installer && $(PYTHON) -m pytest -q
	$(PYTHON) -m pytest -q pipeline/tests tools/tests welcome/tests

# yoi 2, the Rust binary package manager (architecture C50); needs cargo.
test-yoi2:
	cd yoi2 && cargo test -q && cargo clippy -q --all-targets -- -D warnings

lint: lint-shell lint-ebuilds lint-layout lint-dist

lint-shell:
	shellcheck $(SCRIPTS)
	@echo "shellcheck: $(words $(SCRIPTS)) scripts"
	@fail=0; for f in $(LFS_STEPS); do bash -n "$$f" || fail=1; done; \
	echo "bash -n: $(words $(LFS_STEPS)) LFS book steps"; exit $$fail

# find | xargs: the list of ebuilds is longer than one command line allows.
lint-ebuilds:
	@find $(REPO) \( -name '*.ebuild' -o -name '*.eclass' \) -print0 | \
	  xargs -0 -n 200 sh -c 'for f; do bash -n "$$f" || exit 1; done' sh && \
	echo "bash -n: $$(find $(REPO) \( -name '*.ebuild' -o -name '*.eclass' \) | wc -l) ebuilds and eclasses"

# LFS-based: the profile has no parent (no Gentoo profile underneath).
lint-layout:
	@test -f $(REPO)/metadata/layout.conf
	@test "$$(cat $(REPO)/profiles/repo_name)" = yoicore
	@grep -q '^amd64[[:space:]]*yoicore/amd64' $(REPO)/profiles/profiles.desc
	@test ! -e $(REPO)/profiles/yoicore/amd64/parent
	@test -f $(REPO)/sets.conf
	@python3 tools/check_imports.py $(REPO)
	@echo "layout: ok"

pkgcheck:
	tools/pkgcheck-gate.sh $(REPO) work/pkgcheck.txt

selftest:
	@test -n "$(KERNEL)" && test -n "$(FW_CFG_KO)"
	mkdir -p work/vm
	tests/vm/selftest/make-fake-iso.sh $(KERNEL) $(FW_CFG_KO) work/vm/fake.iso
	tests/vm/boot-iso.sh work/vm/fake.iso
	tests/vm/e2e-install.sh --install-only work/vm/fake.iso

# Source archive of yoiCore's own packages (app-admin/yoi, yoi-installer).
# Only the source trees go in (a tree, not a commit: git archive would store
# the commit id), with a fixed mtime and gzip -n, so the same
# sources always give the same bytes (and the same Manifest hashes).
VERSION    ?= 0.1.0
DIST_FILES := LICENSE README.md yoi2 installer welcome \
              repo/yoicore/sets repo/yoicore/profiles repo/yoicore/metadata/layout.conf config/client/etc/portage/binrepos.conf \
              branding/README.md branding/yoi-logo.png branding/yoi-logo-transparent.png \
              branding/yoi-ascii.txt branding/yoi-ascii.ans \
              branding/yoicore.svg branding/yoicore-app.svg branding/yoicore-symbolic.svg branding/yoicore-wallpaper.png branding/yoicore.txt branding/yoicore.ans branding/grub branding/fastfetch branding/kde branding/gnome branding/login branding/system
DIST       := work/dist/yoicore-linux-$(VERSION).tar.gz
DIST_MTIME ?= 2026-01-01T00:00:00Z
GIT        ?= git

.PHONY: dist manifest
dist:
	mkdir -p work/dist
	$(GIT) archive --format=tar --prefix=yoicore-linux-$(VERSION)/ --mtime=$(DIST_MTIME) \
		HEAD^{tree} -- $(DIST_FILES) | gzip -n -9 > $(DIST)
	@echo "wrote $(DIST)"

DIST_PKGS  := $(REPO)/app-admin/yoi $(REPO)/app-admin/yoi-installer $(REPO)/app-admin/yoi-welcome $(REPO)/app-misc/yoicore-branding $(REPO)/app-misc/yoicore-sets

manifest: dist
	$(PYTHON) tools/dist_manifest.py $(DIST) $(DIST_PKGS)

# The bootstrap builds these packages from `make dist` of the commit it runs:
# their Manifests must match it (commit, then `make manifest`).
lint-dist: dist
	$(PYTHON) tools/dist_manifest.py --check $(DIST) $(DIST_PKGS)
