# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Copy terminal output to clipboard"
HOMEPAGE="https://github.com/mptre/yank"
SRC_URI="
	https://github.com/mptre/yank/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-misc/xsel
"
# yoiCore: both install /usr/bin/yank
RDEPEND+=" !sci-biology/emboss"

src_compile() {
	tc-export CC CXX PKG_CONFIG
	emake CC="${CC}" CXX="${CXX}"
}

src_install() {
	dobin yank
	doman yank.1
	einstalldocs
}
