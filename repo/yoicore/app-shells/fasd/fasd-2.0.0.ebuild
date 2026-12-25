# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Command-line productivity booster, offers quick access to files and directories"
HOMEPAGE="https://github.com/whjvenyl/fasd"
SRC_URI="
	https://github.com/whjvenyl/fasd/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

src_compile() {
	tc-export CC CXX PKG_CONFIG
	emake CC="${CC}" CXX="${CXX}"
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" install
	einstalldocs
}
