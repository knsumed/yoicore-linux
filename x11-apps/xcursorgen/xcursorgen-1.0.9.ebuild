# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xorg-meson

DESCRIPTION="create an X cursor file from a collection of PNG images"
LICENSE="HPND"

KEYWORDS="amd64"

RDEPEND="
	x11-libs/libX11
	x11-libs/libXcursor
	media-libs/libpng:0="
DEPEND="${RDEPEND}
	x11-base/xorg-proto"
