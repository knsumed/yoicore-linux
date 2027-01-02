# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Start the preferred terminal emulator"
HOMEPAGE="https://github.com/Vladimir-csp/xdg-terminal-exec"
SRC_URI="https://github.com/Vladimir-csp/xdg-terminal-exec/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	app-text/scdoc
"

src_install() {
	emake DESTDIR="${D}" prefix="${EPREFIX}/usr" install
	einstalldocs
}
