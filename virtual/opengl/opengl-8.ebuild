# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit multilib-build

DESCRIPTION="Virtual for OpenGL implementation"

SLOT="0"
KEYWORDS="amd64"
IUSE="X"

RDEPEND="
	|| (
		media-libs/libglvnd[X?,${MULTILIB_USEDEP}]
		dev-util/mingw64-runtime
	)"
