# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1 xdg

DESCRIPTION="GTK interface for yt-dlp with channels, playlists and a database"
HOMEPAGE="https://tartube.sourceforge.io"
SRC_URI="
	https://github.com/axcore/tartube/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	$(python_gen_cond_dep '
		dev-python/feedparser[${PYTHON_USEDEP}]
		dev-python/pygobject:3[${PYTHON_USEDEP}]
		dev-python/requests[${PYTHON_USEDEP}]
	')
	media-video/ffmpeg
	net-misc/yt-dlp
	x11-libs/gtk+:3[introspection]
	x11-libs/libnotify[introspection]
"

src_prepare() {
	# a wheel cannot hold absolute paths
	sed -e "s@'/usr/share@'share@" -i setup.py || die
	distutils-r1_src_prepare
}

src_compile() {
	# without this the data files go to the directory of the module
	export TARTUBE_PKG_STRICT=1
	distutils-r1_src_compile
}
