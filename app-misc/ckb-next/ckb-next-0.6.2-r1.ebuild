# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Driver for Corsair keyboards and mice"
HOMEPAGE="https://github.com/ckb-next/ckb-next"
SRC_URI="https://github.com/ckb-next/ckb-next/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-libs/quazip:=
	dev-qt/qtbase:6[dbus,gui,network,widgets,xml]
	sys-libs/zlib:=
	virtual/libudev:=
	x11-libs/libX11
	x11-libs/libxcb:=
	x11-libs/xcb-util-wm
"
DEPEND="
	${RDEPEND}
"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DPREFER_QT6=ON
		-DDISABLE_UPDATER=ON
		-DSAFE_INSTALL=OFF
		-DSAFE_UNINSTALL=OFF
		-DWITH_MVIZ=OFF
		-DCMAKE_DISABLE_FIND_PACKAGE_PulseAudio=ON
		-DFORCE_INIT_SYSTEM=openrc
		-DUDEV_RULE_DIRECTORY="${EPREFIX}"/usr/lib/udev/rules.d
	)
	cmake_src_configure
}
