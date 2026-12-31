# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1 pypi

DESCRIPTION="Multiple dispatch for Python functions"
HOMEPAGE="https://github.com/beartype/plum"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"
RESTRICT="test"

# yoiCore: dev-python/plum installs another module "plum"
RDEPEND="
	!dev-python/plum
	dev-python/beartype[${PYTHON_USEDEP}]
	dev-python/rich[${PYTHON_USEDEP}]
	dev-python/typing-extensions[${PYTHON_USEDEP}]
"
BDEPEND="
	dev-python/hatch-vcs[${PYTHON_USEDEP}]
"
