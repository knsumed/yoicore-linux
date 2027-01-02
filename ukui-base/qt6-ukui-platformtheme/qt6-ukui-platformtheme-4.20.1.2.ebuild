# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ukui

DESCRIPTION="Qt 6 platform theme and widget styles of the UKUI desktop"

LICENSE="GPL-2 GPL-3+ LGPL-3+"

DEPEND="
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-qt/qtbase:6=[concurrent,dbus,gui,widgets]
	dev-qt/qtdeclarative:6
	media-libs/fontconfig
	media-libs/freetype
	ukui-base/libkysdk-base
	x11-libs/libX11
"
RDEPEND="${DEPEND}"
