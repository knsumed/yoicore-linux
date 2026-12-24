# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Qt interface for yt-dlp and other command line downloaders"
HOMEPAGE="https://github.com/mhogomchungu/media-downloader"
SRC_URI="
	https://github.com/mhogomchungu/media-downloader/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="|| ( GPL-2 GPL-3 )"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[gui,network,widgets]
"
RDEPEND="
	${DEPEND}
	net-misc/yt-dlp
"

src_configure() {
	local mycmakeargs=(
		-DBUILD_WITH_QT6=ON
	)
	cmake_src_configure
}
