# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

UKUI_ORIG=tar.xz
inherit ukui

DESCRIPTION="Recent files in the UKUI start menu"

LICENSE="GPL-3+"

DEPEND="
	dev-libs/glib:2
	dev-libs/libqtxdg
	dev-qt/qtbase:6[dbus,gui,network,widgets]
	dev-qt/qtdeclarative:6
	ukui-base/libkysdk-system
	ukui-base/ukui-menu
	ukui-base/ukui-quick
"
RDEPEND="${DEPEND}"

src_prepare() {
	# a chat that sends what is typed in the menu to a company
	sed -i '/ernie-bot/d' CMakeLists.txt || die
	ukui_src_prepare
}
