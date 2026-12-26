# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ukui

DESCRIPTION="Start menu of the UKUI desktop"

LICENSE="BSD GPL-3+"

DEPEND="
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-libs/libqtxdg
	dev-qt/qtbase:6=[dbus,gui,network,widgets,X]
	dev-qt/qtdeclarative:6
	kde-frameworks/kwindowsystem:6[wayland,X]
	kde-plasma/kwayland:6
	ukui-base/libkysdk-system
	ukui-base/ukui-quick
	ukui-base/ukui-search
"
RDEPEND="
	${DEPEND}
	sys-apps/accountsservice
"

src_prepare() {
	# the menu crashed for a user whom AccountsService does not list
	sed -i 's/^    QStringList objectPaths = getUserObjectPath();/    m_currentUserInfo = std::make_shared<UserInfoItem>(QString());\n&/' \
		src/utils/sidebar-button-utils.cpp || die
	ukui_src_prepare
}
