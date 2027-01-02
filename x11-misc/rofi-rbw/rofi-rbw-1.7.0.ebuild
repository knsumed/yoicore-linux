# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="Rofi, wofi or fuzzel frontend for the Bitwarden client rbw"
HOMEPAGE="https://github.com/fdw/rofi-rbw"
SRC_URI="
	https://github.com/fdw/rofi-rbw/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/configargparse-1.3[${PYTHON_USEDEP}]
	app-admin/rbw
	|| ( x11-misc/rofi gui-apps/wofi gui-apps/fuzzel )
"
