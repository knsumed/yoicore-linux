# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1 pypi

DESCRIPTION="Reversible data transforms, used by fastai"
HOMEPAGE="https://github.com/AnswerDotAI/fasttransform"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"
RESTRICT="test"

# 0.0.3 and later need fastcore 2
RDEPEND="
	dev-python/plum-dispatch[${PYTHON_USEDEP}]
	sci-ml/fastcore[${PYTHON_USEDEP}]
"
