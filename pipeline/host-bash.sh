#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Current Portage requires bash >= 5.3.  When the host's bash is older
# (Debian 13 ships 5.2), build bash 5.3 into a private prefix and print its
# path, for use as YOI_BASH by tests/portage/emerge.sh.
#
# Usage: YOI_BASH=$(pipeline/host-bash.sh [PREFIX])
set -euo pipefail
prefix=${1:-${XDG_CACHE_HOME:-${HOME}/.cache}/yoicore/bash-5.3}
version=5.3
sha256=0d5cd86965f869a26cf64f4b71be7b96f90a3ba8b3d74e27e8e9d9d5550f31ba

have=$(bash -c 'echo "${BASH_VERSINFO[0]}${BASH_VERSINFO[1]}"')
if (( have >= 53 )); then
	command -v bash
	exit 0
fi
if [[ -x ${prefix}/bin/bash ]]; then
	echo "${prefix}/bin/bash"
	exit 0
fi

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
cd "${work}"
wget --no-verbose --timeout=30 --tries=2 "https://ftp.gnu.org/gnu/bash/bash-${version}.tar.gz" >&2 ||
	wget --no-verbose --timeout=30 "https://distfiles.gentoo.org/distfiles/$(printf %s "bash-${version}.tar.gz" | b2sum | cut -c1-2)/bash-${version}.tar.gz" >&2
echo "${sha256}  bash-${version}.tar.gz" | sha256sum --check --quiet >&2
tar -xf "bash-${version}.tar.gz"
cd "bash-${version}"
./configure --prefix="${prefix}" --without-bash-malloc >&2
make -j"$(nproc)" >&2
make install >&2
echo "${prefix}/bin/bash"
