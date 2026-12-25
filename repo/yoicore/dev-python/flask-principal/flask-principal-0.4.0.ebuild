# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYPI_NO_NORMALIZE=1
PYPI_PN="Flask-Principal"
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Identity management for Flask applications"
HOMEPAGE="http://packages.python.org/Flask-Principal/"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"
