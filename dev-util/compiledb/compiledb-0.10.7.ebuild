# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="Generate the compilation database of make based projects"
HOMEPAGE="https://github.com/nickdiego/compiledb"
SRC_URI="https://github.com/nickdiego/compiledb/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

export SETUPTOOLS_SCM_PRETEND_VERSION=${PV}

RDEPEND="
	$(python_gen_cond_dep '
		dev-python/bashlex[${PYTHON_USEDEP}]
		dev-python/click[${PYTHON_USEDEP}]
	')
"
