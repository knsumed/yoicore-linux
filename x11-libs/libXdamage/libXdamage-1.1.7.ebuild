# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

XORG_MULTILIB=yes
inherit xorg-meson

DESCRIPTION="X.Org Xdamage library"
KEYWORDS="amd64"

RDEPEND=">=x11-libs/libX11-1.6.2[${MULTILIB_USEDEP}]"
DEPEND="${RDEPEND}
	>=x11-libs/libXfixes-5.0.1[${MULTILIB_USEDEP}]
	x11-base/xorg-proto"
