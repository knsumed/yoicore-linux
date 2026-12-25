# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Template system for Python which is compatible with Handlebars.js"
HOMEPAGE="https://github.com/wbond/pybars3"

LICENSE="LGPL-3+"
SLOT="0"
KEYWORDS="amd64"
