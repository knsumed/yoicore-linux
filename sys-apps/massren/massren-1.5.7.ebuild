# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Rename many files in a text editor"
HOMEPAGE="https://github.com/laurent22/massren"
SRC_URI="
	https://github.com/laurent22/massren/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.22.0
"

src_compile() {
	ego build -o massren
}

src_install() {
	dobin massren
	einstalldocs
}
