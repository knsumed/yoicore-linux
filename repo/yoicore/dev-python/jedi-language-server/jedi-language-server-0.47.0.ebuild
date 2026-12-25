# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Language server for Jedi"
HOMEPAGE="https://github.com/pappasam/jedi-language-server"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/cattrs-23.1.2[${PYTHON_USEDEP}]
	>=dev-python/jedi-0.19.2[${PYTHON_USEDEP}]
	>=dev-python/lsprotocol-2023.0.1[${PYTHON_USEDEP}]
	>=dev-python/pygls-2.0.0[${PYTHON_USEDEP}]
	dev-python/docstring-to-markdown[${PYTHON_USEDEP}]
"
