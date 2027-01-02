# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="1f4e0bec44b13dabfa1fe4047aa8eeaccf2f3557"

DESCRIPTION="Kvantum theme in the style of libadwaita"
HOMEPAGE="https://github.com/GabePoel/KvLibadwaita"
SRC_URI="https://github.com/GabePoel/KvLibadwaita/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/KvLibadwaita-${COMMIT}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-themes/kvantum
"

src_install() {
	insinto /usr/share/Kvantum
	doins -r src/.
	einstalldocs
}
