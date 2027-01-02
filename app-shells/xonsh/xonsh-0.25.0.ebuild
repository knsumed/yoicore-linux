# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )
DISTUTILS_USE_PEP517=setuptools
DISTUTILS_SINGLE_IMPL=1

inherit distutils-r1

DESCRIPTION="Shell whose language is a superset of Python"
HOMEPAGE="https://github.com/xonsh/xonsh"
SRC_URI="https://github.com/xonsh/xonsh/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	$(python_gen_cond_dep '
			dev-python/distro[${PYTHON_USEDEP}]
			dev-python/prompt-toolkit[${PYTHON_USEDEP}]
			dev-python/pygments[${PYTHON_USEDEP}]
		')
"
