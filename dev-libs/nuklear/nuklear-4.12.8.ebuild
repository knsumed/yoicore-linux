# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Single-header ANSI C immediate mode cross-platform GUI library"
HOMEPAGE="https://github.com/Immediate-Mode-UI/Nuklear"
SRC_URI="
	https://github.com/Immediate-Mode-UI/Nuklear/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/Nuklear-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

src_compile() { :; }

src_install() {
	doheader nuklear.h
	einstalldocs
}
