# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

LIBRETRO_COMMIT_SHA="8623e490a8773fcb6c10f424cebbdb0ac44e88ea"
LIBRETRO_REPO_NAME="libretro/mupen64plus-libretro-nx"
KEYWORDS="amd64"
inherit libretro-core

DESCRIPTION="Nintendo 64 core for RetroArch"
LICENSE="GPL-2+ LGPL-3 MIT"
SLOT="0"

DEPEND="media-libs/libglvnd"
RDEPEND="${DEPEND}"
BDEPEND="dev-lang/nasm"

src_prepare() {
	# GCC 16's std::fill takes a pointer, not a function
	sed -i -e 's/std::end(cmd), GBI_Unknown/std::end(cmd), \&GBI_Unknown/' GLideN64/src/GBI.cpp || die
	grep -q ', &GBI_Unknown' GLideN64/src/GBI.cpp || die
	libretro-core_src_prepare
}

src_compile() {
	local myemakeargs=(
		HAVE_PARALLEL_RDP=1
		HAVE_PARALLEL_RSP=1
		WITH_DYNAREC=x86_64 # it reads ARCH, which is amd64 here
	)
	libretro-core_src_compile
}
