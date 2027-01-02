# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Python binding for libvips using cffi"
HOMEPAGE="https://github.com/libvips/pyvips"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/cffi-1.0.0[${PYTHON_USEDEP}]
	media-libs/vips
"
BDEPEND="
	>=dev-python/cffi-1.0.0[${PYTHON_USEDEP}]
	>=dev-python/pkgconfig-1.5[${PYTHON_USEDEP}]
"
