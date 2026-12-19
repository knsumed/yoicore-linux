# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xorg-3

DESCRIPTION="uncompile an rgb color-name database"

KEYWORDS="amd64"
DEPEND="${RDEPEND}
	x11-base/xorg-proto"
BDEPEND="x11-misc/util-macros"
