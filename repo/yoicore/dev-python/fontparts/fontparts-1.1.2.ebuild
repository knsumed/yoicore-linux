# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="The replacement for RoboFab"
HOMEPAGE="http://github.com/robotools/fontParts"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/booleanoperations-0.10.0[${PYTHON_USEDEP}]
	>=dev-python/defcon-0.12.2[${PYTHON_USEDEP}]
	>=dev-python/fontmath-0.9.4[${PYTHON_USEDEP}]
	>=dev-python/fonttools-4.60.2[${PYTHON_USEDEP}]
"
BDEPEND="
	>=dev-python/setuptools-scm-9.2.2[${PYTHON_USEDEP}]
	dev-python/vcs-versioning[${PYTHON_USEDEP}]
"
