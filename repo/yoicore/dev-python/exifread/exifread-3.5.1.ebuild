# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Easy to use Python module to extract Exif metadata from digital image files"
HOMEPAGE="https://github.com/ianare/exif-py"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"
