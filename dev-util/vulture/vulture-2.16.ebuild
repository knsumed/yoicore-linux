# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Finds dead code in Python projects"
HOMEPAGE="https://github.com/jendrikseipp/vulture"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"
