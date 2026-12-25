# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="1c068eba8f27b745745a126fa6efac15eebe1450"

DESCRIPTION="Lightweight plugin manager for Zsh"
HOMEPAGE="https://github.com/jandamm/zgenom"
SRC_URI="https://github.com/jandamm/zgenom/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/zgenom-${COMMIT}"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
	dev-vcs/git
"

src_install() {
	insinto /usr/share/zgenom
	doins -r functions options.zsh zgen.zsh zgenom.zsh
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to your shell configuration:"
	elog "  source /usr/share/zgenom/zgenom.zsh"
}
