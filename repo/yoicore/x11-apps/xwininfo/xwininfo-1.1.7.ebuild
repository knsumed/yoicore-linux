# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xorg-meson

DESCRIPTION="window information utility for X"
KEYWORDS="amd64"

RDEPEND="
	>=x11-libs/libxcb-1.6:=
	x11-libs/xcb-util-wm
	x11-libs/xcb-util-errors
"
DEPEND="${RDEPEND}
	x11-base/xorg-proto
	x11-libs/libX11"
