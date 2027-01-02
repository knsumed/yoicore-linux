# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="A plugin for Hatch that runs build scripts and saves their artifacts"
HOMEPAGE="https://github.com/rmorshea/hatch-build-scripts"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-python/hatchling[${PYTHON_USEDEP}]
	dev-python/pathspec[${PYTHON_USEDEP}]
"
