# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="API Documentation for Python Projects"
HOMEPAGE="https://pdoc.dev"

LICENSE="MIT-0"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/jinja2-2.11.0[${PYTHON_USEDEP}]
	>=dev-python/markdown2-2.5.4[${PYTHON_USEDEP}]
	>=dev-python/markupsafe-1.1.1[${PYTHON_USEDEP}]
	>=dev-python/pygments-2.12.0[${PYTHON_USEDEP}]
"
