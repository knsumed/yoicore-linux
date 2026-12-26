# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ukui

# the protocol files of the compositor are the same ones under the MIT licence
_WLCOM="kylin-wayland-compositor_1.3.2.orig.tar.xz"

DESCRIPTION="Qt Quick components and shell framework of the UKUI desktop"
SRC_URI+="
	mirror://debian/pool/main/k/kylin-wayland-compositor/${_WLCOM}
	https://snapshot.debian.org/archive/debian/20261223T000000Z/pool/main/k/kylin-wayland-compositor/${_WLCOM}
"

LICENSE="BSD BSD-2 GPL-2 GPL-3+ LGPL-2 LGPL-2.1 LGPL-3+ MIT"

DEPEND="
	dev-libs/gsettings-qt
	dev-libs/libqtxdg
	dev-libs/wayland
	dev-qt/qt5compat:6[qml]
	dev-qt/qtbase:6=[concurrent,dbus,gui,wayland,widgets,X]
	dev-qt/qtdeclarative:6
	dev-qt/qtwayland:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	kde-plasma/kwayland:6
	media-libs/libglvnd[X]
	media-video/pipewire:=
	ukui-base/kylin-wayland-compositor
	x11-libs/libX11
	x11-libs/libdrm
	x11-libs/libxcb:=
"
RDEPEND="${DEPEND}"
BDEPEND+="
	dev-libs/plasma-wayland-protocols
	dev-libs/wayland-protocols
	dev-qt/qtshadertools:6
	dev-util/wayland-scanner
	kde-frameworks/extra-cmake-modules
"

PATCHES=(
	"${FILESDIR}"/${P}-startup-v2.patch
)

src_prepare() {
	rm platform/wayland/protocol/ukui-startup-v1.xml || die
	cp "${WORKDIR}"/kylin-wayland-compositor-*/protocols/ukui-{blur-v1,shell-v1,startup-v2,window-management}.xml \
		platform/wayland/protocol/ || die
	ukui_src_prepare
}
