# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Task management for the command line"
HOMEPAGE="https://github.com/ultralist/ultralist"
SRC_URI="
	https://github.com/ultralist/ultralist/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.14
"

src_compile() {
	ego build -o bin/ultralist
}

src_install() {
	dobin bin/ultralist
	einstalldocs
}
