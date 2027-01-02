# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ecm

DESCRIPTION="Handling of digital vaccination, test and recovery certificates"
HOMEPAGE="https://www.kde.org"
SRC_URI="
	https://download.kde.org/stable/release-service/${PV}/src/khealthcertificate-${PV}.tar.xz
"

LICENSE="LGPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/openssl:=
	dev-qt/qtbase:6[gui,widgets]
	dev-qt/qtdeclarative:6
	kde-frameworks/karchive:6
	kde-frameworks/kcodecs:6
	kde-frameworks/ki18n:6
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
