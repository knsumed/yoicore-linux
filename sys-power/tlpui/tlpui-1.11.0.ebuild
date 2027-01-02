# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=poetry
PYTHON_COMPAT=( python3_{12..14} )

inherit desktop distutils-r1 xdg

DESCRIPTION="GTK interface for TLP, the laptop power manager"
HOMEPAGE="https://github.com/d4nj1/TLPUI"
SRC_URI="
	https://github.com/d4nj1/TLPUI/archive/refs/tags/tlpui-${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/TLPUI-tlpui-${PV}"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	sys-power/tlp
	x11-libs/gtk+:3[introspection]
	$(python_gen_cond_dep '
		dev-python/pygobject:3[${PYTHON_USEDEP}]
		dev-python/pyyaml[${PYTHON_USEDEP}]
	')
"
