# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KDE_ORG_CATEGORY="graphics"
ECM_TEST="false"
KFMIN=6.27.0
QTMIN=6.11.2
inherit ecm gear.kde.org xdg

DESCRIPTION="Ebook reader and library for EPUB files"
HOMEPAGE="https://apps.kde.org/arianna/"

LICENSE="|| ( GPL-2 GPL-3 ) GPL-3+ LGPL-2+ LGPL-3+ Apache-2.0 BSD BSD-2 MIT OFL-1.1 CC-BY-SA-4.0"
SLOT="6"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/kirigami-addons-1.15.0:6
	>=dev-qt/qtbase-${QTMIN}:6[gui,network,sql,widgets,xml]
	>=dev-qt/qtdeclarative-${QTMIN}:6
	>=dev-qt/qthttpserver-${QTMIN}:6
	>=dev-qt/qtsvg-${QTMIN}:6
	>=dev-qt/qtwebchannel-${QTMIN}:6[qml]
	>=dev-qt/qtwebengine-${QTMIN}:6[qml]
	>=dev-qt/qtwebsockets-${QTMIN}:6
	>=kde-frameworks/baloo-${KFMIN}:6
	>=kde-frameworks/karchive-${KFMIN}:6
	>=kde-frameworks/kcolorscheme-${KFMIN}:6
	>=kde-frameworks/kconfig-${KFMIN}:6
	>=kde-frameworks/kcoreaddons-${KFMIN}:6
	>=kde-frameworks/kcrash-${KFMIN}:6
	>=kde-frameworks/kdbusaddons-${KFMIN}:6
	>=kde-frameworks/kfilemetadata-${KFMIN}:6
	>=kde-frameworks/ki18n-${KFMIN}:6
	>=kde-frameworks/kirigami-${KFMIN}:6
	>=kde-frameworks/kquickcharts-${KFMIN}:6
	>=kde-frameworks/kwindowsystem-${KFMIN}:6
	>=kde-frameworks/qqc2-desktop-style-${KFMIN}:6
"
RDEPEND="
	${DEPEND}
	>=kde-frameworks/kitemmodels-${KFMIN}:6
"

src_prepare() {
	ecm_src_prepare
	# ecm_add_qml_module() is used without its module
	sed -i '0,/^include(ECMFindQmlModule)/s//&\ninclude(ECMQmlModule)/' CMakeLists.txt || die
}
