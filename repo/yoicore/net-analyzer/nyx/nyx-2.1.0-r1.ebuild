# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Command-line status monitor for tor"
HOMEPAGE="https://nyx.torproject.org/"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-python/stem[${PYTHON_USEDEP}]
	sys-process/lsof
	sys-process/procps
"
