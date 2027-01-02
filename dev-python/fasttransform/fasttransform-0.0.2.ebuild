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

# 0.0.3 and later need fastcore 2; plum-dispatch 2.11 lost a
# private method that is called for every transform
RDEPEND="
	<dev-python/plum-dispatch-2.11[${PYTHON_USEDEP}]
	sci-ml/fastcore[${PYTHON_USEDEP}]
"

src_prepare() {
	# pkg_resources is gone from setuptools
	sed -i '/parse_version/d' setup.py || die
	distutils-r1_src_prepare
}
