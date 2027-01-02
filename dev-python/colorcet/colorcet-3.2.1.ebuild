# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Set of useful perceptually uniform colormaps for plotting scientific data"
HOMEPAGE="https://colorcet.holoviz.org"

LICENSE="CC-BY-4.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-python/setuptools-scm-6[${PYTHON_USEDEP}]
"
