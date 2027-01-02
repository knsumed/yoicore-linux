# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xorg-meson

DESCRIPTION="Controls the keyboard layout of a running X server"
KEYWORDS="amd64"

COMMON_DEPEND="
	x11-libs/libxkbfile
	x11-libs/libX11
	x11-libs/libXrandr"
DEPEND="${COMMON_DEPEND}
	x11-base/xorg-proto"
RDEPEND="${COMMON_DEPEND}
	x11-misc/xkeyboard-config"
