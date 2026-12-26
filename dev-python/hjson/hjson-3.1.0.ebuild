# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="JSON for Humans, allows comments and is less error prone"
HOMEPAGE="http://github.com/hjson/hjson-py"

LICENSE="|| ( MIT AFL-3.0 )"
SLOT="0"
KEYWORDS="amd64"
