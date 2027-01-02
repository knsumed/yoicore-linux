# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Various utility functions, new data types and helpers for SQLAlchemy"
HOMEPAGE="https://github.com/kvesteri/sqlalchemy-utils"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/sqlalchemy-2.0[${PYTHON_USEDEP}]
"
