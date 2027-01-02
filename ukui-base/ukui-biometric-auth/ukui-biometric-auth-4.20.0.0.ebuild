# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_ORIG=tar.xz
inherit ukui

DESCRIPTION="Password window (polkit agent) of the UKUI desktop"

LICENSE="GPL-3+ MIT"

DEPEND="
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-libs/openssl:=
	dev-qt/qtbase:6[dbus,gui,network,widgets,xml]
	dev-qt/qtsvg:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	media-libs/opencv:=
	sys-auth/polkit-qt
	sys-libs/pam
	ukui-base/libkysdk-applications
	ukui-base/libkysdk-system
	ukui-base/ukui-interface
	x11-libs/libX11
"
RDEPEND="${DEPEND}"
