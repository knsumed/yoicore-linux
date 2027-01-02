# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Click plugin to show the command tree of your CLI"
HOMEPAGE="https://github.com/whwright/click-command-tree"
S="${WORKDIR}/click-command-tree-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-python/click[${PYTHON_USEDEP}]
"
