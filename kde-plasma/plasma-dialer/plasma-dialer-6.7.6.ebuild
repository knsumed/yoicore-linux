# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KFMIN=6.26.0
QTMIN=6.11.2
inherit ecm plasma.kde.org xdg

DESCRIPTION="Phone calls for Plasma Mobile"
HOMEPAGE="https://apps.kde.org/plasma.dialer/"

LICENSE="BSD CC0-1.0 GPL-2 GPL-2+ GPL-3 LGPL-2+ LGPL-2.1 LGPL-2.1+ LGPL-3"
SLOT="6"
KEYWORDS="amd64"

COMMON_DEPEND="
	dev-libs/kirigami-addons:6
	dev-libs/libphonenumber:=
	dev-libs/wayland
	>=dev-qt/qtbase-${QTMIN}:6=[dbus,gui,sql,sqlite,wayland,widgets]
	>=dev-qt/qtdeclarative-${QTMIN}:6
	>=dev-qt/qtmultimedia-${QTMIN}:6[qml]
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
	media-sound/callaudiod
"
RDEPEND="${COMMON_DEPEND}
	net-misc/modemmanager
"
DEPEND="${COMMON_DEPEND}
	dev-libs/plasma-wayland-protocols
"
BDEPEND="
	>=dev-qt/qtbase-${QTMIN}:6[wayland]
	dev-util/wayland-scanner
	virtual/pkgconfig
"
