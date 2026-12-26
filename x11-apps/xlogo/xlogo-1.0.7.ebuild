# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xorg-3

DESCRIPTION="X Window System logo"

KEYWORDS="amd64"

RDEPEND="
	x11-libs/libXrender
	x11-libs/libXext
	x11-libs/libXt
	x11-libs/libXft
	x11-libs/libXaw
	x11-libs/libSM
	x11-libs/libXmu
	x11-libs/libX11"
DEPEND="${RDEPEND}
	x11-base/xorg-proto"

XORG_CONFIGURE_OPTIONS=( --with-render )

# Linked whenever the build finds them.
RDEPEND+=" x11-libs/libxkbfile"
DEPEND+=" x11-libs/libxkbfile"
