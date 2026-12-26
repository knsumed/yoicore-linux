# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="A highly flexible and configurable OSC to JACK MIDI (and back) bridge"
HOMEPAGE="https://github.com/ssj71/osc2midi"
SRC_URI="
	https://github.com/ssj71/osc2midi/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/OSC2MIDI-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/liblo
	virtual/jack
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	# the type of the callback argument in current liblo
	sed -i 's/void \*data, void \*user_data/lo_message data, void *user_data/' src/oscserver.c || die
	cmake_src_prepare
}

src_configure() {
	local mycmakeargs=(
		-DCMAKE_POLICY_VERSION_MINIMUM=3.5
	)
	cmake_src_configure
}
