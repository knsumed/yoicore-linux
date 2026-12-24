# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Creates a hosts file that blocks advertising, tracking and malware domains"
HOMEPAGE="https://hblock.molinero.dev"
SRC_URI="
	https://github.com/hectorm/hblock/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	net-misc/curl
"

src_compile() { :; }

src_install() {
	dobin hblock
	doman hblock.1
	einstalldocs
}
