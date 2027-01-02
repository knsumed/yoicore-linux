# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Find files in the home directory that could follow the XDG standard"
HOMEPAGE="https://github.com/b3nj5m1n/xdg-ninja"
SRC_URI="
	https://github.com/b3nj5m1n/xdg-ninja/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/jq
"

src_install() {
	dobin xdg-ninja.sh
	dosym xdg-ninja.sh /usr/bin/xdg-ninja
	insinto /usr/share/xdg-ninja
	doins -r programs
	doman man/xdg-ninja.1
	einstalldocs
}
