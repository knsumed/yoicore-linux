# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=flit
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="SQLAlchemy integration with marshmallow"
HOMEPAGE="https://github.com/marshmallow-code/marshmallow-sqlalchemy"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/marshmallow-4.0.0[${PYTHON_USEDEP}]
	>=dev-python/sqlalchemy-1.4.40[${PYTHON_USEDEP}]
"
