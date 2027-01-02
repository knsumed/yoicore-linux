# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Render MathML and LaTeX Math to SVG without Latex installation"
HOMEPAGE="https://ziamath.readthedocs.io"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/ziafont-0.10[${PYTHON_USEDEP}]
	dev-python/latex2mathml[${PYTHON_USEDEP}]
"
