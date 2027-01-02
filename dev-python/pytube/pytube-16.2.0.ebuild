# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Library and command-line utility for downloading YouTube videos"
HOMEPAGE="https://github.com/pytube/pytube"

LICENSE="Unlicense"
SLOT="0"
KEYWORDS="amd64"
