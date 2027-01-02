# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Wire protocol library for local IPC of the Hypr ecosystem"
HOMEPAGE="https://github.com/hyprwm/hyprwire"
SRC_URI="https://github.com/hyprwm/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0/${PV}"
KEYWORDS="amd64"
# The tests want a Wayland session or gtest and are not built.
RESTRICT="test"

RDEPEND="
	>=gui-libs/hyprutils-0.14.5:=
	dev-libs/libffi:=
	dev-libs/pugixml:=
"
DEPEND="
	${RDEPEND}
"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=( -DBUILD_TESTING=OFF )
	cmake_src_configure
}
