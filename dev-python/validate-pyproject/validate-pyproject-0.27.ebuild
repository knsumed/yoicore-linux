# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="Validation of pyproject.toml files"
HOMEPAGE="https://github.com/abravalheri/validate-pyproject"
SRC_URI="
	https://files.pythonhosted.org/packages/source/v/validate_pyproject/validate_pyproject-${PV}.tar.gz
"
S="${WORKDIR}/validate_pyproject-${PV}"

LICENSE="MPL-2.0 MIT BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-python/fastjsonschema[${PYTHON_USEDEP}]
	dev-python/packaging[${PYTHON_USEDEP}]
	dev-python/trove-classifiers[${PYTHON_USEDEP}]
"
BDEPEND="
	dev-python/setuptools-scm[${PYTHON_USEDEP}]
"
