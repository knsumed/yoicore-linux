# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KDE_ORG_CATEGORY="plasma-mobile"
KFMIN=6.26.0
QTMIN=6.11.2
inherit ecm gear.kde.org xdg

DESCRIPTION="Contacts application for Plasma Mobile"
HOMEPAGE="https://apps.kde.org/phonebook/"

LICENSE="CC0-1.0 GPL-2 GPL-3 GPL-3+ LGPL-2+"
SLOT="0"
KEYWORDS="amd64"

COMMON_DEPEND="
	dev-libs/kirigami-addons:6
	>=dev-qt/qtbase-${QTMIN}:6[gui,widgets]
	>=dev-qt/qtdeclarative-${QTMIN}:6
	>=dev-qt/qtsvg-${QTMIN}:6
	>=kde-frameworks/kconfig-${KFMIN}:6
	>=kde-frameworks/kcontacts-${KFMIN}:6
	>=kde-frameworks/kcoreaddons-${KFMIN}:6
	>=kde-frameworks/ki18n-${KFMIN}:6
	>=kde-frameworks/kirigami-${KFMIN}:6
	>=kde-frameworks/kpeople-${KFMIN}:6
"
RDEPEND="${COMMON_DEPEND}
	>=dev-qt/qt5compat-${QTMIN}:6[qml]
"
DEPEND="${COMMON_DEPEND}"
