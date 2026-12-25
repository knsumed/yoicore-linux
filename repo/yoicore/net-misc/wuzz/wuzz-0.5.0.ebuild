# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Interactive HTTP inspection in the terminal"
HOMEPAGE="https://github.com/asciimoo/wuzz"
SRC_URI="
	https://github.com/asciimoo/wuzz/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="AGPL-3"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.14
"

src_compile() {
	ego build -o wuzz
}

src_install() {
	dobin wuzz
	einstalldocs
}
