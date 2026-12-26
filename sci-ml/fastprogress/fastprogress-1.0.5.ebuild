# Copyright 2025-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8
PYTHON_COMPAT=( python3_{11..14} )
DISTUTILS_USE_PEP517=setuptools
inherit distutils-r1 pypi

DESCRIPTION="Simple and flexible progress bar for Jupyter Notebook and console"
HOMEPAGE="https://fastprogress.fast.ai/"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

# 1.1 needs python-fasthtml, a web framework
RDEPEND="sci-ml/fastcore[${PYTHON_USEDEP}]"

src_prepare() {
	# pkg_resources is gone from setuptools
	sed -i '/parse_version/d' setup.py || die
	distutils-r1_src_prepare
}
