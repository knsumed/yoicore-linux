# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Python library for the creation of PostScript and PDF files"
HOMEPAGE="https://pyx-project.org/"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"
