# yoiCore-linux: developer entry points (test plan §1, §7).
#   make test      L1: unit tests (yoi, installer, pipeline, tools)
#   make lint      L2: shellcheck, bash -n on ebuilds/eclasses, repository layout
#   make check     test + lint
#   make selftest  QEMU harness self-test with a fake ISO
#                  (KERNEL=vmlinuz FW_CFG_KO=qemu_fw_cfg.ko or "builtin")

PYTHON  ?= python3
REPO    := repo/yoicore
# bootstrap/lfs/<version>/*.sh are the LFS book's commands, kept verbatim:
# syntax-checked only, not shellcheck'ed.
SCRIPTS := $(shell find bootstrap pipeline tests -name '*.sh' -not -path 'bootstrap/lfs/*')
LFS_STEPS := $(shell find bootstrap/lfs -name '*.sh')
EBUILDS := $(shell find $(REPO) -name '*.ebuild' -o -name '*.eclass')

.PHONY: check test lint lint-shell lint-ebuilds lint-layout selftest

check: test lint

test:
	cd yoi && $(PYTHON) -m pytest -q
	cd installer && $(PYTHON) -m pytest -q
	$(PYTHON) -m pytest -q pipeline/tests tools/tests

lint: lint-shell lint-ebuilds lint-layout

lint-shell:
	shellcheck $(SCRIPTS)
	@echo "shellcheck: $(words $(SCRIPTS)) scripts"
	@fail=0; for f in $(LFS_STEPS); do bash -n "$$f" || fail=1; done; \
	echo "bash -n: $(words $(LFS_STEPS)) LFS book steps"; exit $$fail

lint-ebuilds:
	@fail=0; for f in $(EBUILDS); do bash -n "$$f" || fail=1; done; \
	echo "bash -n: $(words $(EBUILDS)) ebuilds and eclasses"; exit $$fail

# LFS-based: the profile has no parent (no Gentoo profile underneath).
lint-layout:
	@test -f $(REPO)/metadata/layout.conf
	@test "$$(cat $(REPO)/profiles/repo_name)" = yoicore
	@grep -q '^amd64[[:space:]]*yoicore/amd64' $(REPO)/profiles/profiles.desc
	@test ! -e $(REPO)/profiles/yoicore/amd64/parent
	@test -f $(REPO)/sets.conf
	@echo "layout: ok"

selftest:
	@test -n "$(KERNEL)" && test -n "$(FW_CFG_KO)"
	mkdir -p work/vm
	tests/vm/selftest/make-fake-iso.sh $(KERNEL) $(FW_CFG_KO) work/vm/fake.iso
	tests/vm/boot-iso.sh work/vm/fake.iso
	tests/vm/e2e-install.sh --install-only work/vm/fake.iso
