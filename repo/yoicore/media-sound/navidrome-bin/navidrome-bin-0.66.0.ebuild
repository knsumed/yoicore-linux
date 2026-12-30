# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Your own music server, for the web and for Subsonic players"
HOMEPAGE="https://www.navidrome.org/"
SRC_URI="https://github.com/navidrome/navidrome/releases/download/v${PV}/navidrome_${PV}_linux_amd64.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="-* amd64"
RESTRICT="strip"

RDEPEND="
	acct-group/navidrome
	acct-user/navidrome
	media-video/ffmpeg
"

QA_PREBUILT="usr/bin/navidrome"

src_install() {
	dobin navidrome
	dodoc README.md
	newinitd "${FILESDIR}"/navidrome.initd navidrome

	insinto /etc/navidrome
	doins "${FILESDIR}"/navidrome.toml

	diropts -o navidrome -g navidrome -m 0750
	keepdir /var/lib/navidrome
}

pkg_postinst() {
	elog "Set the directory of your music in /etc/navidrome/navidrome.toml, then"
	elog "  rc-update add navidrome default && rc-service navidrome start"
	elog "and open http://localhost:4533"
}
