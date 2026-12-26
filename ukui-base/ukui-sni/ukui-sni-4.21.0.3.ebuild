# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ukui

DESCRIPTION="System tray of the UKUI desktop"

LICENSE="BSD GPL-2 GPL-3+ LGPL-2 LGPL-2.1"

DEPEND="
	dev-libs/gsettings-qt
	dev-libs/libqtxdg
	dev-qt/qtbase:6=[dbus,gui,network,widgets,X]
	dev-qt/qtdeclarative:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	kde-plasma/kwayland:6
	media-libs/opencv:=
	ukui-base/ukui-quick
	ukui-base/ukui-search
	x11-libs/libX11
	x11-libs/libXtst
	x11-libs/libxcb:=
	x11-libs/xcb-util
	x11-libs/xcb-util-image
"
RDEPEND="${DEPEND}"
BDEPEND+="
	kde-frameworks/extra-cmake-modules
"
