# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="C++ interface to encode/decode audio with AMBE3000 based devices in packet mode"
HOMEPAGE="https://github.com/f4exb/serialDV"
SRC_URI="
	https://github.com/f4exb/serialDV/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/serialDV-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DCMAKE_POLICY_VERSION_MINIMUM=3.5
	)
	cmake_src_configure
}
