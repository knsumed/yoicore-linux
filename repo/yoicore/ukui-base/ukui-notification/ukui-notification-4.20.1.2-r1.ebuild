# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ukui

DESCRIPTION="Notification server of the UKUI desktop"

LICENSE="BSD GPL-3+"

DEPEND="
	dev-libs/gsettings-qt
	dev-qt/qtbase:6[dbus,gui,network,widgets]
	dev-qt/qtdeclarative:6
	kde-plasma/kwayland:6
	ukui-base/libkysdk-applications
	ukui-base/ukui-control-center
	ukui-base/ukui-quick
	ukui-base/ukui-search
"
RDEPEND="${DEPEND}"
BDEPEND+="
	app-text/doxygen
	kde-frameworks/extra-cmake-modules
"

src_install() {
	ukui_src_install
	# x11-misc/notification-daemon has a file called after the bus name
	mv "${ED}"/usr/share/dbus-1/services/org.{freedesktop,ukui}.Notifications.service || die
}
