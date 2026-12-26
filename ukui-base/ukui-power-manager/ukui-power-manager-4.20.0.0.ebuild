# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_DEB=2
UKUI_ORIG=tar.xz
UKUI_BUILD=qmake
inherit ukui

DESCRIPTION="Power management of the UKUI desktop"

LICENSE="GPL-2+ GPL-3+ LGPL-2.1+"

DEPEND="
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-qt/qtbase:6[dbus,gui,network,widgets]
	kde-frameworks/kwindowsystem:6[wayland,X]
	sys-apps/pciutils
	sys-power/upower:=
	ukui-base/libkysdk-applications
	ukui-base/libkysdk-base
	ukui-base/libkysdk-system
	ukui-base/ukui-control-center
	ukui-base/ukui-interface
	x11-libs/libX11
	x11-libs/libXext
	x11-libs/libXrandr
"
RDEPEND="${DEPEND}"

src_install() {
	ukui_src_install
	fperms -R +x /usr/share/ukui-power-manager/tlp
	insinto /etc/kylin-config/basic
	doins registeredQDbus/conf/org.ukui.powermanagement.yaml
	# switches the screen saver of X off for every desktop
	rm -r "${ED}"/usr/share/X11 || die
}
