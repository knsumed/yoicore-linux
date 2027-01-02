# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_BUILD=qmake
inherit ukui

DESCRIPTION="File manager and desktop icons of the UKUI desktop"

LICENSE="BSD GPL-3+ LGPL-2+ LGPL-3+ MIT"

DEPEND="
	app-text/poppler:=[qt6]
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-libs/openssl:=
	dev-libs/wayland
	dev-qt/qt5compat:6
	dev-qt/qtbase:6=[concurrent,dbus,gui,network,widgets,X,xml]
	dev-qt/qtdeclarative:6
	dev-qt/qtremoteobjects:6
	dev-qt/qtsvg:6
	gnome-base/dconf
	kde-frameworks/kwindowsystem:6[wayland,X]
	kde-plasma/kwayland:6
	kde-plasma/libkscreen:6=
	media-libs/libcanberra
	sys-auth/polkit
	sys-fs/udisks:2
	ukui-base/libkysdk-applications
	ukui-base/libkysdk-desktop
	ukui-base/libkysdk-system
	ukui-base/ukui-interface
	ukui-base/ukui-search
	x11-libs/libX11
	x11-libs/libXrandr
	x11-libs/libXtst
	x11-libs/libnotify
	x11-libs/libxkbcommon
"
RDEPEND="
	${DEPEND}
	app-cdr/dvd+rw-tools
	gnome-base/gvfs
"

src_prepare() {
	# an option of the Microsoft compiler
	find . -name '*.pr[io]' -exec sed -i '/-execution-charset:utf-8/d' {} + || die
	# a chained comparison, which Clang refuses
	sed -i 's/> 0 > 0/> 0/' libpeony-qt/controls/directory-view/view/icon-view/icon-view.cpp || die
	# exported symbols of Qt are protected: the programs here cannot link with them
	sed -i 's/Q_DECL_EXPORT/Q_DECL_IMPORT/' libpeony-qt/volumeManager.h || die
	ukui_src_prepare
}

src_install() {
	ukui_src_install
	# converts the desktop of Peony before 4.20
	rm "${ED}"/usr/bin/update-desktop-grid || die
}
