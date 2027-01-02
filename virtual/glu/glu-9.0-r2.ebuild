# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit multilib-build

DESCRIPTION="Virtual for OpenGL utility library"

SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	|| (
		>=media-libs/glu-9.0.0-r1[${MULTILIB_USEDEP}]
		dev-util/mingw64-runtime
	)"
