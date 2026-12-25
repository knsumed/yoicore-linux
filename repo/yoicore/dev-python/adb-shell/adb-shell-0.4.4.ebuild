# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="A Python implementation of ADB with shell and FileSync functionality"
HOMEPAGE="https://github.com/JeffLIrion/adb_shell"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"
