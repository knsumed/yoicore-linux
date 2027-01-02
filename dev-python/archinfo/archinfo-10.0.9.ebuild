# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Classes with architecture-specific information useful to other projects"
HOMEPAGE="https://api.angr.io/projects/archinfo/en/latest/"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"
