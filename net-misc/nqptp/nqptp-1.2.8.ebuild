# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="Precision time daemon for shairport-sync (AirPlay 2)"
HOMEPAGE="https://github.com/mikebrady/nqptp"
SRC_URI="
	https://github.com/mikebrady/nqptp/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

src_prepare() {
	default
	eautoreconf
}

src_install() {
	dosbin nqptp
	doman nqptp.8
	newinitd "${FILESDIR}"/nqptp.initd nqptp
	einstalldocs
}
