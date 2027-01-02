# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1

DESCRIPTION="7-Zip archive library and command-line tool in Python"
HOMEPAGE="https://github.com/miurahr/py7zr"
SRC_URI="
	https://files.pythonhosted.org/packages/source/p/py7zr/py7zr-${PV}.tar.gz
"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-arch/brotli[python,${PYTHON_USEDEP}]
	dev-python/inflate64[${PYTHON_USEDEP}]
	dev-python/multivolumefile[${PYTHON_USEDEP}]
	dev-python/psutil[${PYTHON_USEDEP}]
	dev-python/pybcj[${PYTHON_USEDEP}]
	dev-python/pycryptodome[${PYTHON_USEDEP}]
	dev-python/pyppmd[${PYTHON_USEDEP}]
	dev-python/texttable[${PYTHON_USEDEP}]
"
BDEPEND="
	dev-python/setuptools-scm[${PYTHON_USEDEP}]
"

python_prepare_all() {
	# the Crypto namespace of dev-python/pycryptodome instead of Cryptodome
	sed -i -e 's/Cryptodome/Crypto/' $(grep -rl Cryptodome py7zr) || die
	sed -i -e 's/pycryptodomex/pycryptodome/' pyproject.toml || die
	distutils-r1_python_prepare_all
}
