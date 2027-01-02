# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_BUILD=qmake
inherit ukui

DESCRIPTION="Network icons and dialogs for the lock screen of UKUI"

LICENSE="GPL-2+ MIT"

DEPEND="
	app-crypt/libsecret
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-qt/qtbase:6[concurrent,dbus,gui,network,widgets]
	dev-qt/qtsvg:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	kde-frameworks/networkmanager-qt:6
	net-misc/networkmanager
	ukui-base/libkylin-nm-base
	ukui-base/libkysdk-applications
"
RDEPEND="${DEPEND}"
