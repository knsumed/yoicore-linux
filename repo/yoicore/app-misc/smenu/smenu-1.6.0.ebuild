# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Selection filter for the terminal"
HOMEPAGE="https://github.com/p-gen/smenu"
SRC_URI="https://github.com/p-gen/smenu/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	sys-libs/ncurses:=
"
RDEPEND="${DEPEND}"
