# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Scriptable video frameserver, improved version of AviSynth"
HOMEPAGE="https://avs-plus.net"
SRC_URI="
	https://github.com/AviSynth/AviSynthPlus/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/AviSynthPlus-${PV}"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/devil
	media-libs/libsoundtouch:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	# Clang uses the C++ library of GCC here, not libc++
	sed -i 's/SYSLIB "c++")/SYSLIB "stdc++")/' avs_core/CMakeLists.txt || die
	cmake_src_prepare
}
