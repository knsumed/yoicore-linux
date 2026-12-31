# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ukui

DESCRIPTION="Window switcher and workspace overview of the UKUI desktop"

LICENSE="BSD GPL-2 GPL-3+ LGPL-2+ LGPL-3"

DEPEND="
	dev-libs/gsettings-qt
	dev-libs/libqtxdg
	dev-qt/qtbase:6=[concurrent,dbus,gui,network,widgets]
	dev-qt/qtdeclarative:6
	kde-frameworks/kconfig:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/kglobalaccel:6
	kde-frameworks/ki18n:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	media-libs/libglvnd[X]
	ukui-base/libkysdk-system
	ukui-base/ukui-quick
	ukui-base/ukui-search
"
RDEPEND="${DEPEND}"
BDEPEND+="
	kde-frameworks/extra-cmake-modules
"

src_install() {
	ukui_src_install
	# installed as a data file, but the autostart entry starts it
	fperms +x /usr/bin/ukui-window-switch
}
