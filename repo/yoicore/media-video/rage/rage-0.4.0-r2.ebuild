# Copyright 2022 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson xdg

DESCRIPTION="Video and audio player written using EFL (command: rage-player)"
HOMEPAGE="https://www.enlightenment.org/about-rage"
SRC_URI="https://download.enlightenment.org/rel/apps/rage/${P}.tar.xz"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="|| ( dev-libs/efl[X] dev-libs/efl[wayland] )
	>=dev-libs/efl-1.26.1[gstreamer]
	media-plugins/gst-plugins-meta[ffmpeg]"
RDEPEND="${DEPEND}"

src_install() {
	meson_src_install
	# yoiCore: rage is the file encryption (app-crypt/rage)
	mv "${ED}"/usr/bin/rage{,-player} || die
	sed -i 's/^Exec=rage/&-player/' "${ED}"/usr/share/applications/rage.desktop || die
}

pkg_postinst() {
	xdg_pkg_postinst

	elog "Control your media file support with media-plugins/gst-plugins-meta[*]"
	elog "and/or media-video/ffmpeg[*]"
}
