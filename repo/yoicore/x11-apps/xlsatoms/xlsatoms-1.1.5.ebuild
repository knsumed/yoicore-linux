# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xorg-meson

DESCRIPTION="list interned atoms defined on server"
KEYWORDS="amd64"

RDEPEND="x11-libs/libxcb:="
DEPEND="${RDEPEND}
	x11-base/xorg-proto"
