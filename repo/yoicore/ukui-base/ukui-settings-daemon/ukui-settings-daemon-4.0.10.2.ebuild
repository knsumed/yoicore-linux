# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_BUILD=qmake
inherit ukui

DESCRIPTION="Settings daemon of the UKUI desktop"

LICENSE="GPL-2+ GPL-3+ LGPL-2.1+ HPND"

DEPEND="
	app-misc/ddcutil:=
	app-misc/geoclue:2.0
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-libs/libgudev
	dev-libs/wayland
	dev-qt/qtbase:6=[dbus,gui,network,widgets,X,xml]
	dev-qt/qtsensors:6
	dev-qt/qtsvg:6
	gnome-base/dconf
	gnome-base/gnome-desktop:3=
	kde-frameworks/kconfig:6
	kde-frameworks/kglobalaccel:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	kde-plasma/kwayland:6
	kde-plasma/libkscreen:6=
	mate-base/libmatekbd
	mate-base/mate-desktop
	media-libs/fontconfig
	media-libs/harfbuzz:=
	media-libs/imlib2
	media-libs/lcms:2
	media-libs/libcanberra
	media-libs/libcanberra-gtk3
	media-libs/libpulse
	>=ukui-base/libkysdk-applications-3.0.1.2-r1
	ukui-base/libkysdk-system
	ukui-base/ukui-interface
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/libXcursor
	x11-libs/libXfixes
	x11-libs/libXi
	x11-libs/libXrandr
	x11-libs/libXtst
	x11-libs/libnotify
	x11-libs/libwnck:3
	x11-libs/libxcb:=
	x11-libs/libxklavier
	x11-libs/xcb-util
	x11-misc/colord:=
"
RDEPEND="
	${DEPEND}
	x11-apps/xinput
	x11-apps/xrdb
"
BDEPEND+="
	dev-util/intltool
	x11-base/xorg-proto
"

src_prepare() {
	# some plugins still name the Qt 5 library
	find plugins -name '*.pro' -exec sed -i -E 's/([^l])gsettings-qt( |\\|$)/\1gsettings-qt6\2/' {} + || die
	# a QString in a printf() call, which Clang refuses
	sed -i 's/screensParam\.toLatin1()\.data(),appName)/screensParam.toLatin1().data())/' plugins/xrandr/xrandr-dbus.cpp || die
	sed -i 's/mode is none", senderOutput->name())/mode is none", qPrintable(senderOutput->name()))/I' \
		plugins/xrandr/xrandr-manager.cpp || die
	ukui_src_prepare
}
