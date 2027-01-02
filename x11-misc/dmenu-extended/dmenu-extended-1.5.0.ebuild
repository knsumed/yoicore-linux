# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="Find and open files, folders and applications with dmenu"
HOMEPAGE="https://github.com/MarkHedleyJones/dmenu-extended"
SRC_URI="https://github.com/MarkHedleyJones/dmenu-extended/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-misc/dmenu
"
