# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ecm

DESCRIPTION="Itinerary and boarding pass management application"
HOMEPAGE="https://apps.kde.org/itinerary"
SRC_URI="
	https://download.kde.org/stable/release-service/${PV}/src/itinerary-${PV}.tar.xz
"

LICENSE="BSD LGPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/khealthcertificate
	dev-libs/kirigami-addons:6
	dev-libs/kosmindoormap
	dev-libs/kpublictransport
	dev-libs/qcoro
	dev-libs/qtkeychain:=
	dev-qt/qtbase:6[gui,widgets]
	dev-qt/qtdeclarative:6
	dev-qt/qtlocation:6
	dev-qt/qtmultimedia:6
	dev-qt/qtpositioning:6
	kde-apps/kitinerary
	kde-apps/kpkpass
	kde-frameworks/kcalendarcore:6
	kde-frameworks/kcontacts:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/kcrash:6
	kde-frameworks/kdbusaddons:6
	kde-frameworks/kfilemetadata:6
	kde-frameworks/kguiaddons:6
	kde-frameworks/kholidays:6
	kde-frameworks/ki18n:6
	kde-frameworks/kio:6
	kde-frameworks/kirigami:6
	kde-frameworks/kitemmodels:6
	kde-frameworks/knotifications:6
	kde-frameworks/kunitconversion:6
	kde-frameworks/kwindowsystem:6
	kde-frameworks/prison:6
	kde-frameworks/qqc2-desktop-style:6
	net-libs/libquotient
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
