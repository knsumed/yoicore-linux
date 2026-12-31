# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_DEB=2
UKUI_ORIG=tar.xz
UKUI_BUILD=qmake
inherit ukui

DESCRIPTION="Bluetooth tools of the UKUI desktop"

LICENSE="GPL-2+ GPL-3+"

DEPEND="
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-qt/qtbase:6[dbus,gui,widgets]
	dev-qt/qtdeclarative:6
	kde-frameworks/bluez-qt:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	ukui-base/libkysdk-applications
	ukui-base/libkysdk-system
	ukui-base/ukui-control-center
	ukui-base/ukui-interface
	ukui-base/ukui-quick
	x11-libs/libX11
	x11-libs/libXcursor
	x11-libs/libXi
	x11-libs/libXinerama
	x11-libs/libXrandr
"
# yoiCore: it reads the settings schema of the panel and crashes without it.
RDEPEND="
	${DEPEND}
	net-wireless/bluez
	ukui-base/ukui-panel
"

src_install() {
	ukui_src_install
	newinitd "${FILESDIR}"/ukui-bluetooth.initd ukui-bluetooth
	insinto /etc/bluetooth
	newins - ukui-bluetooth.conf <<-EOF
		[conf]
		switch=true
	EOF
}
