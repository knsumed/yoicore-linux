# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="AirPlay audio receiver"
HOMEPAGE="https://github.com/mikebrady/shairport-sync"
SRC_URI="
	https://github.com/mikebrady/shairport-sync/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	acct-group/audio
	dev-libs/libconfig:=
	dev-libs/openssl:=
	dev-libs/popt
	media-libs/alsa-lib
	media-libs/libpulse
	media-libs/soxr
	media-video/pipewire:=
	net-dns/avahi[dbus]
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	eautoreconf
}

src_configure() {
	# AirPlay 1; AirPlay 2 would need nqptp running and its own FFmpeg options
	econf --sysconfdir="${EPREFIX}"/etc --with-alsa --with-pulseaudio --with-pipewire \
		--with-soxr --with-avahi --with-ssl=openssl --with-metadata
}

src_install() {
	default
	newinitd "${FILESDIR}"/shairport-sync.initd shairport-sync
}
