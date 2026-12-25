# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Show which processes use inotify watches"
HOMEPAGE="https://github.com/mikesart/inotify-info"
SRC_URI="https://github.com/mikesart/inotify-info/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

src_compile() {
	emake CC="$(tc-getCC)" CXX="$(tc-getCXX)" LD="$(tc-getCXX)" VERBOSE=1
}

src_install() {
	dobin _release/inotify-info
	einstalldocs
}
