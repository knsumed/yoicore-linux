# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Read text one word at a time in the terminal"
HOMEPAGE="https://github.com/pasky/speedread"
SRC_URI="https://github.com/pasky/speedread/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-lang/perl
"

src_install() {
	dobin speedread
	einstalldocs
}
