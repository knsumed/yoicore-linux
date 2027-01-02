# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ecm

DESCRIPTION="UnifiedPush client components"
HOMEPAGE="https://www.kde.org"
SRC_URI="
	https://download.kde.org/stable/release-service/${PV}/src/kunifiedpush-${PV}.tar.xz
"

LICENSE="LGPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/openssl:=
	dev-qt/qtbase:6[gui,widgets]
	dev-qt/qtdeclarative:6
	dev-qt/qtwebsockets:6
	kde-frameworks/kcmutils:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/kcrash:6
	kde-frameworks/ki18n:6
	kde-frameworks/kservice:6
	kde-frameworks/solid:6
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
