# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=poetry
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="Turn a Click application into a terminal interface"
HOMEPAGE="https://github.com/Textualize/trogon"
SRC_URI="https://github.com/Textualize/trogon/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-python/click[${PYTHON_USEDEP}]
	dev-python/textual[${PYTHON_USEDEP}]
"
