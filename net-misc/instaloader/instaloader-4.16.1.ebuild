# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="Download pictures and videos from Instagram with their captions"
HOMEPAGE="https://instaloader.github.io"
SRC_URI="
	https://github.com/instaloader/instaloader/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	$(python_gen_cond_dep 'dev-python/requests[${PYTHON_USEDEP}]')
"
