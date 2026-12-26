# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="98792b55c2ebf4ab4cafffb0780e0c4185fdc03d"

DESCRIPTION="Limit the bandwidth of network adapters"
HOMEPAGE="https://github.com/magnific0/wondershaper"
SRC_URI="https://github.com/magnific0/wondershaper/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/wondershaper-${COMMIT}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
	sys-apps/iproute2
"

src_compile() { :; }

src_install() {
	dosbin wondershaper
	insinto /etc/conf.d
	newins wondershaper.conf wondershaper
	einstalldocs
}
