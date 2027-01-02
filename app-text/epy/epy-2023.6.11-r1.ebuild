# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=poetry
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="Reader of EPUB, MOBI and FictionBook files for the terminal"
HOMEPAGE="https://github.com/wustho/epy"
SRC_URI="https://github.com/wustho/epy/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

PATCHES=( "${FILESDIR}"/${P}-imghdr.patch )
