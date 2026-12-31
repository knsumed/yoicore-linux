# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ukui

DESCRIPTION="Search for programs, files and settings of the UKUI desktop"

LICENSE="BSD GPL-2+ GPL-3+ MIT RSA"

DEPEND="
	dev-db/sqlite:3
	dev-libs/glib:2
	dev-libs/gsettings-qt
	dev-libs/libqtxdg
	dev-libs/xapian:=
	dev-qt/qtbase:6[concurrent,dbus,gui,network,sql,sqlite,widgets,xml]
	dev-qt/qtdeclarative:6
	dev-qt/qtremoteobjects:6
	dev-util/google-perftools:=
	ukui-base/kysdk-ai-common
	ukui-base/libkysdk-ai-private
	ukui-base/libkysdk-applications
	ukui-base/libkysdk-system
	ukui-base/ukui-control-center
	ukui-base/ukui-file-metadata
	ukui-base/ukui-interface
	ukui-base/ukui-quick
	ukui-base/ukui-service-manager
"
RDEPEND="${DEPEND}"

PATCHES=( "${FILESDIR}"/${P}-cedar-out-of-bounds.patch )

src_prepare() {
	# a desktop widget for the Qt 5 ukui-app-widget, which nothing creates
	sed -i \
		-e '/ukui-appwidget-\(manager\|provider\)/d' \
		-e '/^ *search-app-widget-plugin\/search\.cpp/d' \
		-e '/^install(FILES \${APP_WIDGET_FILES_PRE}/d' \
		-e '/^install(FILES$/,/\/usr\/share\/appwidget/d' \
		-e '/^install(FILES \${UKUI_SEARCH_APP_WIDGET_QM_FILES}/d' \
		frontend/CMakeLists.txt || die
	sed -i -e '/search-app-widget-plugin/d' -e '/AppWidgetPlugin/d' frontend/mainwindow.h || die
	ukui_src_prepare
}
