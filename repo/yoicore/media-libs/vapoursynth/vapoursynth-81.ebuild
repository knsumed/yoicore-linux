# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=meson-python
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="Video processing framework, scripted in Python"
HOMEPAGE="http://www.vapoursynth.com"
SRC_URI="
	https://github.com/vapoursynth/vapoursynth/archive/refs/tags/R${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/vapoursynth-R${PV}"

LICENSE="LGPL-2.1+ OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/zimg:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-lang/nasm
	dev-python/cython[${PYTHON_USEDEP}]
	virtual/pkgconfig
"
