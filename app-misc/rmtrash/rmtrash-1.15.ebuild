# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="rm and rmdir that put files into the trash"
HOMEPAGE="https://github.com/PhrozenByte/rmtrash"
SRC_URI="https://github.com/PhrozenByte/rmtrash/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/trash-cli
	app-shells/bash
	sys-apps/which
"

src_install() {
	dobin rmtrash rmdirtrash
	einstalldocs
}
