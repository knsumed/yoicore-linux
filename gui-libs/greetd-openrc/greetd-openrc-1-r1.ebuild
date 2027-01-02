# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="OpenRC service for greetd"
HOMEPAGE="https://git.sr.ht/~kennylevinsen/greetd"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

# display-manager-setup waits for the graphics driver.
RDEPEND="
	gui-libs/greetd
	>=gui-libs/display-manager-init-1.1.2-r4
"

src_install() {
	newinitd "${FILESDIR}/greetd.initd" greetd
}

pkg_postinst() {
	elog "Start greetd at boot with: rc-update add greetd default"
}
