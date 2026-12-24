# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_DEB=3
UKUI_ORIG=tar.xz
inherit ukui

DESCRIPTION="Side bar of the UKUI desktop: notifications, quick settings"

LICENSE="BSD GPL-2 GPL-3+ LGPL-3"

DEPEND="
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-qt/qt5compat:6[qml]
	dev-qt/qtbase:6=[dbus,gui,network,widgets,X]
	dev-qt/qtdeclarative:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	kde-plasma/kwayland:6
	media-libs/opencv:=
	ukui-base/libkysdk-system
	ukui-base/ukui-notification
	ukui-base/ukui-quick
	ukui-base/ukui-search
	x11-libs/libX11
	x11-libs/libxcb:=
"
RDEPEND="${DEPEND}"
