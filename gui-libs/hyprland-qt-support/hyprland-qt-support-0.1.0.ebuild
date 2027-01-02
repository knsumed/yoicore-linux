# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Qt 6 QML style of the Hypr applications"
HOMEPAGE="https://github.com/hyprwm/hyprland-qt-support"
SRC_URI="https://github.com/hyprwm/hyprland-qt-support/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-libs/hyprlang-0.6.8:=
	dev-qt/qtbase:6[gui]
	dev-qt/qtdeclarative:6
"
DEPEND="
	${RDEPEND}
"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=( -DINSTALL_QMLDIR=/usr/$(get_libdir)/qt6/qml )
	cmake_src_configure
}
