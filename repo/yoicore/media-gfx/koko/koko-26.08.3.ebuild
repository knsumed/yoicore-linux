# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KDE_ORG_CATEGORY="graphics"
KFMIN=6.27.0
QTMIN=6.11.2
inherit ecm gear.kde.org xdg

DESCRIPTION="Image gallery for phones and computers"
HOMEPAGE="https://apps.kde.org/koko/"

LICENSE="BSD BSD-2 CC0-1.0 CC-BY-4.0 GPL-2 GPL-2+ GPL-3 LGPL-2+ LGPL-2.1 LGPL-2.1+ LGPL-3"
SLOT="0"
KEYWORDS="amd64"

COMMON_DEPEND="
	dev-libs/kirigami-addons:6
	dev-libs/kirigami-app-components:6
	>=dev-qt/qtbase-${QTMIN}:6=[cups,gui,sql,sqlite,widgets,X]
	>=dev-qt/qtdeclarative-${QTMIN}:6
	>=dev-qt/qtpositioning-${QTMIN}:6
	>=dev-qt/qtsvg-${QTMIN}:6
	>=kde-frameworks/kconfig-${KFMIN}:6
	>=kde-frameworks/kconfigwidgets-${KFMIN}:6
	>=kde-frameworks/kcoreaddons-${KFMIN}:6
	>=kde-frameworks/kcrash-${KFMIN}:6
	>=kde-frameworks/kdbusaddons-${KFMIN}:6
	>=kde-frameworks/kdeclarative-${KFMIN}:6
	>=kde-frameworks/kfilemetadata-${KFMIN}:6
	>=kde-frameworks/ki18n-${KFMIN}:6
	>=kde-frameworks/kio-${KFMIN}:6
	>=kde-frameworks/kirigami-${KFMIN}:6
	>=kde-frameworks/knotifications-${KFMIN}:6
	>=kde-frameworks/kwindowsystem-${KFMIN}:6
	>=kde-frameworks/purpose-${KFMIN}:6
	media-gfx/exiv2:=
	media-libs/kquickimageeditor:6
	x11-libs/libxcb:=
"
RDEPEND="${COMMON_DEPEND}
	>=dev-qt/qtmultimedia-${QTMIN}:6[qml]
"
DEPEND="${COMMON_DEPEND}"

src_prepare() {
	# upstream uses the command without its module
	sed -i '1i include(ECMQmlModule)' src/models/CMakeLists.txt || die
	ecm_src_prepare
}
