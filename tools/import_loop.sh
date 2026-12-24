#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Import many packages, one after the other, by the rules of the large import
# (architecture C65): each one is resolved with its dependencies on its own and
# taken only if it leaves the base system alone.  Runs in .github/workflows/import.yml.
#
# Environment: GENTOO, GURU (repository checkouts), PORTAGE_SRC, YOI_BASH
# Usage:
#   tools/import_loop.sh candidates              packages of both that we neither have nor refused
#   tools/import_loop.sh run LIST OUT MINUTES    in a clean checkout of its own; writes
#                                                OUT.ok, OUT.bad (package reason) and the index
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
: "${GENTOO:?}" "${GURU:?}"
refused=docs/data/import-refused.txt
base=docs/data/reference-build-list.txt

packages() { (cd "$1" && printf '%s\n' */*/*.ebuild) | cut -d/ -f1,2 | sort -u; }

# One line for the refusal, from the output of the last resolution.
reason() {
	local x v='-[0-9][^ :]*'
	if x=$(grep -m1 -oE '^- .*\(masked by: [^)]*\)?' "$1"); then
		echo "masked: ${x#- }"
	elif x=$(grep -m1 -A1 'has unmet requirements' "$1" | sed -nE "s/^- (.*)${v}::.*/\1/p" | grep .); then
		echo "requirement of ${x}: $(grep -A1 'constraints are unsatisfied' "$1" | sed -n '2s/^ *//p' | cut -c1-110)"
	elif x=$(grep -oE '^stopped: cannot import .*' "$1" | tail -n1 | sed 's, in /.*,,; s,^stopped: ,,' | grep .); then
		echo "${x}"
	elif x=$(grep -oE 'no ebuilds (built with USE flags )?to satisfy "[^"]*"' "$1" | tail -n1 | sed -E 's/\[(abi_x86[^]]*)\]//' | grep .); then
		echo "${x} (for $(grep -m1 -oP 'required by "\K[^"]*(?=::)' "$1"))"
	elif grep -q 'slot conflict' "$1"; then
		echo "slot conflict: $(sed '1,/slot conflict/d' "$1" | grep -m1 -E '^[a-z0-9-]+/[^ ]+:')"
	elif grep -q 'circular dependencies' "$1"; then
		echo "cycle: $(sed '1,/circular dependencies/d' "$1" | grep -m1 -oE '\([^:]*' | cut -c2-)"
	elif x=$(grep -A3 'USE changes are necessary' "$1" | grep -m1 -E '^[>=]'); then
		echo "needs USE ${x}"
	else
		echo "unresolved: $(grep -vE '^$|^stopped:' "$1" | tail -n1 | cut -c1-120)"
	fi
}

if [[ ${1:-} == candidates ]]; then
	{ packages "${GENTOO}"; packages "${GURU}"; } | sort -u |
		grep -vE '^(sec-policy|sec-keys|acct-group|acct-user|virtual|app-xemacs|dev-ada|dev-haskell|sys-kernel|sys-devel|llvm-core|llvm-runtimes)/' |
		comm -23 - <(packages repo/yoicore) |
		comm -23 - <(cut -d' ' -f1 "${refused}" | sort -u) |
		comm -23 - <(grep -hoE '^[a-z0-9-]+/[A-Za-z0-9_+-]+$' "${GENTOO}/profiles/package.mask" "${GURU}/profiles/package.mask" | sort -u)
	exit
fi

[[ ${1:-} == run ]] || { sed -n '/^# Usage/,/^set/{/^#/p}' "$0" >&2; exit 2; }
list=$2 out=$3 end=$((SECONDS + $4 * 60))
useflags=repo/yoicore/profiles/yoicore/amd64/package.use
touch "${out}.ok" "${out}.bad"
sed -E 's/-[0-9][^/]*$//' "${base}" | sort -u > "${out}.base"

while read -r p; do
	((SECONDS < end)) || break
	if [[ -d repo/yoicore/${p} ]]; then echo "${p} dep" >> "${out}.ok"; continue; fi
	why=unresolved ok=
	for _ in 1 2 3 4; do
		rc=0
		timeout 600 python3 tools/close_deps.py --gentoo "${GENTOO}" --overlay "${GURU}" --allow-testing --other-versions \
			--list "${out}.lst" "${p}" > "${out}.log" 2>&1 < /dev/null || rc=$?
		sed -i 's/\x1b\[[0-9;]*[mK]//g' "${out}.log"
		changes=$(git status --short -uall repo)
		# What must not come in: systemd, a second toolchain or interpreter, and
		# qtwebengine and kernels, which are built on their own.
		if x=$(grep '^??' <<< "${changes}" | grep -m1 -oE 'dev-qt/qtwebengine|sys-apps/systemd/|dev-lang/python/|llvm-core/|llvm-runtimes/|sys-devel/gcc/|dev-lang/rust(-bin)?/|dev-lang/ghc/|dev-lang/gnat[^/]*/|sys-kernel/[^/]*'); then
			why="needs ${x}"; break
		fi
		if x=$(grep '^ M' <<< "${changes}" | grep -vE 'IMPORTS|package\.use|profiles/categories|licenses|[^/]+/[^/]+/(Manifest|metadata\.xml|files/.*)$' | head -n1 | grep .); then
			why="changes ${x# M }"; break
		fi
		((rc == 0)) && { ok=1; break; }
		new=$(sed '1,/USE changes are necessary to proceed/d' "${out}.log" |
			sed -nE 's/^[>=<~]*([a-z0-9-]+\/[A-Za-z0-9_+-]+)-[0-9][^ ]* (.+)$/\1 \2/p')
		[[ -n ${new} ]] || break
		if x=$(cut -d' ' -f1 <<< "${new}" | grep -m1 -xFf "${out}.base"); then why="would change $(grep -m1 "^${x} " <<< "${new}")"; break; fi
		if x=$(grep -m1 -E '^(media-libs/mesa|x11-libs/(libdrm|wxGTK|gdk-pixbuf|gtk\+)|media-video/ffmpeg|media-video/pipewire|x11-base/xorg|app-emulation/libguestfs|dev-qt/qt(base|webengine)|gui-libs/gtk)|systemd| -[a-z]' <<< "${new}"); then
			why="would change $(grep -m1 "^${x}" <<< "${new}")"; break
		fi
		printf '# for %s\n%s\n' "${p}" "${new}" >> "${useflags}"
	done
	if [[ -n ${ok} ]]; then
		echo "${p} ok" >> "${out}.ok"
		git add -A repo
	else
		[[ ${why} != unresolved ]] || why=$(reason "${out}.log")
		echo "${p} ${why}" >> "${out}.bad"
		git checkout -q -- repo
		git clean -fdq repo
	fi
done < "${list}"
