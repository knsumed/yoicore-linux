# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Pythonic HTML generation/templating (no template files)"
HOMEPAGE="https://github.com/sanic-org/html5tagger"

LICENSE="Unlicense"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	dev-python/hatch-vcs[${PYTHON_USEDEP}]
"
