# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit gnome2

DESCRIPTION="Easy to use, fast and lightweight mapping application (fork of tangogps)"
HOMEPAGE="https://www.foxtrotgps.org/"
SRC_URI="https://www.foxtrotgps.org/releases/${P}.tar.xz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/libxml2:2=
	gnome-base/libglade
	media-libs/libexif
	net-misc/curl
	>=sci-geosciences/gpsd-2.90:=
	sys-apps/dbus
	x11-libs/gtk+:2
"
# yoiCore: for the converters of points of interest
RDEPEND="
	${DEPEND}
	dev-lang/python[sqlite]
	dev-python/beautifulsoup4
	dev-python/feedparser
"
BDEPEND="
	dev-util/intltool
	sys-devel/gettext
	virtual/pkgconfig
"

PATCHES=(
	"${FILESDIR}/${P}-gpsd-api9.patch"
	"${FILESDIR}/${P}-gcc10.patch"
	"${FILESDIR}/${P}-fix-some-receivers.patch"
	# yoiCore: sqlite3 of Python, SQLAlchemy 2 has another interface;
	# feedparser gives the longitude first
	"${FILESDIR}/${P}-poi-scripts.patch"
)
