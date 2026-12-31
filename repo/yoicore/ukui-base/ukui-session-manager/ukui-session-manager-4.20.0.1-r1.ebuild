# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_ORIG=tar.xz
inherit ukui

DESCRIPTION="Session manager of the UKUI desktop"

LICENSE="GPL-2+ GPL-3+ LGPL-2.1+ MIT"

DEPEND="
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-qt/qtbase:6[dbus,gui,widgets]
	kde-frameworks/kconfig:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/kidletime:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	kde-plasma/kwayland:6
	kde-plasma/libkscreen:6=
	ukui-base/libkysdk-base
	ukui-base/libkysdk-system
	ukui-base/ukui-interface
	x11-libs/libICE
	x11-libs/libSM
	x11-libs/libX11
	x11-libs/libXtst
"
RDEPEND="
	${DEPEND}
	ukui-base/ukui-settings-daemon
	x11-misc/xdg-user-dirs
"

src_install() {
	ukui_src_install
	fperms +x /etc/ukui/ukui-session/configSpecialMode
	# the X11 session needs a window manager of UKUI, which is not packaged
	rm -r "${ED}"/usr/share/xsessions "${ED}"/etc/X11 "${ED}"/etc/polkit-1/localauthority || die
}
