# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="OpenRC service for greetd (Gentoo's greetd only ships a systemd unit)"
HOMEPAGE="https://git.sr.ht/~kennylevinsen/greetd"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="gui-libs/greetd"

src_install() {
	newinitd "${FILESDIR}/greetd.initd" greetd
}

pkg_postinst() {
	elog "Start greetd at boot with: rc-update add greetd default"
}
