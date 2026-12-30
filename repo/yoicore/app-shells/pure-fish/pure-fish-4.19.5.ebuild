# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Pretty, minimal and fast prompt for the fish shell"
HOMEPAGE="https://github.com/pure-fish/pure"
SRC_URI="https://github.com/pure-fish/pure/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/pure-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="app-shells/fish"

src_compile() { :; }

src_install() {
	insinto /usr/share/fish/vendor_functions.d
	doins functions/*.fish
	insinto /usr/share/fish/vendor_conf.d
	doins conf.d/*.fish
	einstalldocs
}
