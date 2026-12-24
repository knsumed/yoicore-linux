# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="C library for reading virtual slide images"
HOMEPAGE="https://openslide.org"
SRC_URI="
	https://github.com/openslide/openslide/releases/download/v${PV}/openslide-${PV}.tar.xz
"

LICENSE="LGPL-2.1"
SLOT="0"
KEYWORDS="amd64"
# needs a separate set of slides
RESTRICT="test"

DEPEND="
	app-arch/zstd:=
	dev-db/sqlite:3
	dev-libs/glib:2
	dev-libs/libxml2:=
	media-libs/libjpeg-turbo:=
	media-libs/libpng:=
	media-libs/openjpeg:=
	media-libs/tiff:=
	sci-libs/libdicom
	sys-libs/zlib:=
	x11-libs/cairo
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
