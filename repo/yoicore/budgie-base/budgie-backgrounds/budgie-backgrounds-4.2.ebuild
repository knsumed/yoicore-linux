# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Wallpapers of the Budgie desktop"
HOMEPAGE="https://github.com/BuddiesOfBudgie/budgie-backgrounds"
SRC_URI="https://github.com/BuddiesOfBudgie/${PN}/releases/download/v${PV}/${PN}-v${PV}.tar.xz"
S="${WORKDIR}/${PN}-${PV}"

LICENSE="CC0-1.0"
SLOT="0"
KEYWORDS="amd64"

# The pictures are installed as JPEG XL.
RDEPEND="media-libs/libjxl[gdk-pixbuf]"
BDEPEND="
	media-gfx/imagemagick[jpeg]
	media-libs/libjxl[jpeg]
"

src_configure() {
	local emesonargs=( -Dimage_optimizer=cjxl )
	meson_src_configure
}
