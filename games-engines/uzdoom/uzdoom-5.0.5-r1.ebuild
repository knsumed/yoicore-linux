# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit cmake python-any-r1 xdg

DESCRIPTION="Play Doom and its mods with modern graphics, follows GZDoom"
HOMEPAGE="https://github.com/UZDoom/UZDoom"
SRC_URI="https://github.com/UZDoom/UZDoom/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/UZDoom-${PV}"

LICENSE="GPL-3+ Apache-2.0 BSD BZIP2 CC-BY-4.0 LGPL-2.1+ LGPL-3+ MIT OFL-1.1 ZLIB"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-arch/bzip2:=
	llvm-runtimes/openmp
	media-libs/alsa-lib
	media-libs/libsdl2[joystick,opengl,sound,video,vulkan]
	media-libs/libvpx:=
	media-libs/libwebp:=
"
RDEPEND="
	${DEPEND}
	media-libs/libsndfile
	media-libs/openal
	media-libs/vulkan-loader
	media-sound/mpg123-base
"
BDEPEND="
	${PYTHON_DEPS}
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DBUILD_SHARED_LIBS=OFF
		# Pictures out of the commercial games
		-DBUILD_NONFREE=OFF
		-DENABLE_IWYU=OFF
		-DFORCE_INTERNAL_WEBP=OFF
		-DFORCE_NO_LTO=ON
		-DINSTALL_DOCS_PATH="share/doc/${PF}"
		-DNO_STRIP=ON
		-DSEND_ANON_STATS=OFF
		-DSYSTEMINSTALL=ON
	)
	cmake_src_configure
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "The engine needs the data of a game, for example games-fps/freedoom,"
	elog "in ~/.config/uzdoom or /usr/share/games/doom."
}
