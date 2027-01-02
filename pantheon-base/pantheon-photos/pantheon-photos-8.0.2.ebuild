# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Photo manager of the Pantheon desktop"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	dev-db/sqlite:3
	dev-libs/glib:2
	dev-libs/granite6
	dev-libs/libgee:0.8=
	dev-libs/libgudev:=
	dev-libs/libportal:=[gtk,vala]
	gui-libs/libhandy:1[vala]
	media-libs/gexiv2:0.16=[vala]
	media-libs/gst-plugins-base:1.0
	media-libs/gstreamer:1.0
	media-libs/libexif
	media-libs/libgphoto2:=
	media-libs/libraw:=
	media-libs/libwebp:=
	sci-geosciences/geocode-glib:2
	x11-libs/gtk+:3
"
RDEPEND="${DEPEND}"
