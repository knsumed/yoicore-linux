# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xorg-3

DESCRIPTION="X.Org bitmap application"
KEYWORDS="amd64"

RDEPEND="
	x11-libs/libX11
	x11-libs/libXaw
	x11-libs/libXmu
	x11-libs/libXt
	x11-misc/xbitmaps"
DEPEND="${RDEPEND}
	x11-base/xorg-proto"
