# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="WhatsApp Web client based on Qt WebEngine"
HOMEPAGE="https://github.com/keshavbhatt/whatsie"
SRC_URI="
	https://github.com/keshavbhatt/whatsie/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	>=dev-qt/qtbase-6.11:6[concurrent,gui,network,widgets]
	>=dev-qt/qtsvg-6.11:6
	>=dev-qt/qtwebchannel-6.11:6
	>=dev-qt/qtwebengine-6.11:6[widgets]
"
RDEPEND="${DEPEND}"

src_configure() {
	local mycmakeargs=(
		-DWHATSIE_BUILD_TESTS=OFF
		# otherwise it converts the dictionaries that happen to be installed
		-DWHATSIE_HUNSPELL_DIR="${T}"/none
	)
	cmake_src_configure
}
