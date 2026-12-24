# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_DEB=3
UKUI_BUILD=qmake
inherit ukui

DESCRIPTION="Notification, shortcut and theme libraries of the UKUI desktop"
S="${WORKDIR}/${PN}"

LICENSE="LGPL-3+"

DEPEND="
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-qt/qtbase:6[dbus,gui,widgets]
	dev-qt/qtmultimedia:6
	gnome-base/dconf
	kde-frameworks/kconfig:6
	kde-frameworks/kglobalaccel:6
"
RDEPEND="${DEPEND}"
