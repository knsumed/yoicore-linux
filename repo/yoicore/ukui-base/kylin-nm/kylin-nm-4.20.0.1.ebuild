# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_BUILD=qmake
inherit ukui

DESCRIPTION="Network applet and settings of the UKUI desktop"

LICENSE="BSD GPL-2+ GPL-3+ MIT"

DEPEND="
	app-crypt/libsecret
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-qt/qtbase:6[concurrent,dbus,gui,network,widgets]
	dev-qt/qtdeclarative:6
	dev-qt/qtsvg:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	kde-frameworks/networkmanager-qt:6
	net-libs/libnma
	net-misc/networkmanager
	sys-libs/libcap
	ukui-base/libkysdk-applications
	ukui-base/libkysdk-system
	ukui-base/ukui-control-center
	ukui-base/ukui-interface
	ukui-base/ukui-quick
	x11-libs/gtk+:3
	x11-libs/libX11
"
RDEPEND="
	${DEPEND}
	gnome-extra/nm-applet
"
