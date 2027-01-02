# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="Command line control of the Caelestia desktop shell"
HOMEPAGE="https://github.com/caelestia-dots/cli"
SRC_URI="https://github.com/caelestia-dots/cli/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/cli-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

export SETUPTOOLS_SCM_PRETEND_VERSION=${PV}

RDEPEND="
	$(python_gen_cond_dep '
		dev-python/materialyoucolor[${PYTHON_USEDEP}]
		dev-python/pillow[${PYTHON_USEDEP}]
	')
"
BDEPEND="
	$(python_gen_cond_dep '
		dev-python/hatch-vcs[${PYTHON_USEDEP}]
	')
"
