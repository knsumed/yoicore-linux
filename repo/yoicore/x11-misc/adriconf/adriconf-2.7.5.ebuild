# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="GUI tool to configure Mesa drivers by setting options and writing them to the standard drirc file"
HOMEPAGE="https://gitlab.freedesktop.org/mesa/adriconf"
SRC_URI="
	https://gitlab.freedesktop.org/mesa/adriconf/-/archive/v${PV}/adriconf-v${PV}.tar.bz2 -> ${P}.tar.bz2
"
S="${WORKDIR}/adriconf-v${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-cpp/glibmm:2.68
	dev-cpp/gtkmm:4.0
	dev-libs/glib:2
	dev-libs/libsigc++:3
	dev-libs/pugixml
	media-libs/libglvnd
	media-libs/mesa
	sys-apps/pciutils
	x11-libs/libdrm
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DENABLE_UNIT_TESTS=OFF
	)
	cmake_src_configure
}
