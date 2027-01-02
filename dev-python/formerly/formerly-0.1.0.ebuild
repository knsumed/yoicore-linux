# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Deprecate a class that users inherit from"
HOMEPAGE="https://github.com/scrapy/formerly"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"
