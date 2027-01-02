# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Like ls, but for images: thumbnails in the terminal with sixel graphics"
HOMEPAGE="https://github.com/hackerb9/lsix"
SRC_URI="
	https://github.com/hackerb9/lsix/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
	media-gfx/imagemagick
"

src_install() {
	dobin lsix
	einstalldocs
}
