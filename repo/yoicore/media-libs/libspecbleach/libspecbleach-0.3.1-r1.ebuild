# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="C library for audio noise reduction"
HOMEPAGE="https://github.com/lucianodato/libspecbleach"
SRC_URI="
	https://github.com/lucianodato/libspecbleach/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	llvm-runtimes/openmp
	sci-libs/fftw:3.0=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
