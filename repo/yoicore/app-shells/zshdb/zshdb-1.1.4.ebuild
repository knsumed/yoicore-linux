# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="A debugger for zsh scripts"
HOMEPAGE="https://github.com/rocky/zshdb"
SRC_URI="
	https://github.com/Trepan-Debuggers/zshdb/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
"
BDEPEND="
	app-shells/zsh
"

src_prepare() {
	default
	eautoreconf
}
