# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	glob@0.3.3
	lexopt@0.3.1
	libc@0.2.180
"

inherit cargo

DESCRIPTION="Manage Linux kernel initramfs cpio files written in Rust"
HOMEPAGE="https://github.com/bdrung/3cpio"
SRC_URI="
	https://github.com/bdrung/3cpio/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/3cpio-${PV}"

LICENSE="ISC"
# Dependent crate licenses
LICENSE+=" MIT"
SLOT="0"
KEYWORDS="amd64"

QA_FLAGS_IGNORED="usr/bin/.*"
