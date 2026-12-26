# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Graphical client for the Music Player Daemon"
HOMEPAGE="https://github.com/nullobsi/cantata"
SRC_URI="https://github.com/nullobsi/cantata/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[concurrent,dbus,gui,network,sql,sqlite,widgets]
	dev-qt/qtmultimedia:6
	dev-qt/qtsvg:6
	kde-frameworks/karchive:6
	kde-frameworks/kitemviews:6
	dev-libs/libcdio:=
	dev-libs/libcdio-paranoia:=
	media-libs/libebur128:=
	media-libs/libmtp:=
	media-libs/musicbrainz:5=
	media-libs/taglib:=
	media-sound/mpg123-base
	media-video/ffmpeg:=
	net-dns/avahi
	virtual/libudev:=
	virtual/zlib:=
"
RDEPEND="${DEPEND}
	media-sound/mpd
"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		# CD titles come from MusicBrainz
		-DENABLE_CDDB=OFF
	)
	cmake_src_configure
}
