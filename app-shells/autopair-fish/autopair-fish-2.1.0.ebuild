# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Insert and delete matching brackets and quotes in fish"
HOMEPAGE="https://github.com/jorgebucaran/autopair.fish"
SRC_URI="https://github.com/jorgebucaran/autopair.fish/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/autopair.fish-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/fish
"

src_install() {
	insinto /usr/share/fish/vendor_conf.d
	doins conf.d/*.fish
	einstalldocs
}
