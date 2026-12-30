# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

LIBRETRO_CORE_NAME="mednafen_psx_hw"
LIBRETRO_COMMIT_SHA="942961947767fb672464ee785516cb47fbfe1af5"
LIBRETRO_REPO_NAME="libretro/beetle-psx-libretro"
KEYWORDS="amd64"
inherit libretro-core

DESCRIPTION="PlayStation core for RetroArch, drawn by the graphics card"
LICENSE="GPL-2+"
SLOT="0"

DEPEND="
	media-libs/libglvnd
"
RDEPEND="${DEPEND}"

src_compile() {
	local myemakeargs=( HAVE_HW=1 )
	libretro-core_src_compile
}
