# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="dff519f972103f91384f360f270614184de8aa92"

PYTHON_COMPAT=( python3_{12..14} )

inherit python-single-r1

DESCRIPTION="Matrix rain for the terminal with katakana and more"
HOMEPAGE="https://github.com/will8211/unimatrix"
SRC_URI="https://github.com/will8211/unimatrix/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/unimatrix-${COMMIT}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"

RDEPEND="${PYTHON_DEPS}"
BDEPEND="${PYTHON_DEPS}"

src_compile() { :; }

src_install() {
	python_newscript unimatrix.py unimatrix
	einstalldocs
}
