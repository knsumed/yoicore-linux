# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KFMIN=6.26.0
QTMIN=6.11.2
inherit ecm plasma.kde.org xdg

DESCRIPTION="Text and picture messages (SMS and MMS) for Plasma Mobile"
HOMEPAGE="https://apps.kde.org/spacebar/"

LICENSE="GPL-2 GPL-2+ GPL-3"
SLOT="6"
KEYWORDS="amd64"

COMMON_DEPEND="
	dev-db/futuresql:=
	dev-libs/kirigami-addons:6
	dev-libs/libphonenumber:=
	dev-libs/qcoro[dbus]
	>=dev-qt/qtbase-${QTMIN}:6[concurrent,dbus,gui,sql,sqlite,widgets]
	>=dev-qt/qtdeclarative-${QTMIN}:6
	>=kde-frameworks/kconfig-${KFMIN}:6
	>=kde-frameworks/kcontacts-${KFMIN}:6
	>=kde-frameworks/kcoreaddons-${KFMIN}:6
	>=kde-frameworks/kcrash-${KFMIN}:6
	>=kde-frameworks/kdbusaddons-${KFMIN}:6
	>=kde-frameworks/ki18n-${KFMIN}:6
	>=kde-frameworks/kio-${KFMIN}:6
	>=kde-frameworks/kirigami-${KFMIN}:6
	>=kde-frameworks/knotifications-${KFMIN}:6
	>=kde-frameworks/kpeople-${KFMIN}:6
	>=kde-frameworks/kwindowsystem-${KFMIN}:6
	>=kde-frameworks/modemmanager-qt-${KFMIN}:6
	net-dns/c-ares:=
	net-misc/curl
"
RDEPEND="${COMMON_DEPEND}
	net-misc/modemmanager
"
DEPEND="${COMMON_DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
