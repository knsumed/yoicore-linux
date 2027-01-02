# Copyright 1999-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8
inherit xorg-3

DESCRIPTION="plain text display program for the X Window System"
KEYWORDS="amd64"

RDEPEND="
	x11-libs/libXaw
	x11-libs/libXt
"
DEPEND="${RDEPEND}
	x11-base/xorg-proto
"
