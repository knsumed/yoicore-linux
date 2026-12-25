# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Interactive manager of Node.js versions"
HOMEPAGE="https://github.com/tj/n"
SRC_URI="https://github.com/tj/n/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/n-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
	|| ( net-misc/curl net-misc/wget )
"

src_compile() { :; }

src_install() {
	dobin bin/n
	einstalldocs
}
