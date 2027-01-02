# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Type-safe YAML parser that parses a restricted subset of the YAML specificaton"
HOMEPAGE="https://hitchdev.com/strictyaml"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/python-dateutil-2.6.0[${PYTHON_USEDEP}]
"
