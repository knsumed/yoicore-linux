# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_ORIG=tar.xz
inherit ukui

DESCRIPTION="Panel of the UKUI desktop"

LICENSE="BSD GPL-3+"

DEPEND="
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-libs/libqtxdg
	dev-libs/wayland
	dev-qt/qt5compat:6[qml]
	dev-qt/qtbase:6[concurrent,dbus,gui,network,wayland,widgets,X]
	dev-qt/qtdeclarative:6
	dev-qt/qtremoteobjects:6
	dev-qt/qtwayland:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	kde-plasma/kwayland:6
	ukui-base/libkysdk-applications
	ukui-base/libkysdk-system
	ukui-base/ukui-control-center
	ukui-base/ukui-quick
	ukui-base/ukui-search
"
RDEPEND="
	${DEPEND}
	ukui-base/ukui-sni
"
