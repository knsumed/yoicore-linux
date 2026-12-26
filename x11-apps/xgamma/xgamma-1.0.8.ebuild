# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xorg-meson

DESCRIPTION="Alter a monitor's gamma correction through the X server"
KEYWORDS="amd64"

RDEPEND="
	x11-libs/libXxf86vm
	x11-libs/libX11"
DEPEND="${RDEPEND}
	x11-base/xorg-proto"
