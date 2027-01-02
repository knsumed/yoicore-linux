# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYPI_NO_NORMALIZE=1
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Python code to talk to YubiKeys"
HOMEPAGE="https://github.com/Yubico/python-yubico"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"
