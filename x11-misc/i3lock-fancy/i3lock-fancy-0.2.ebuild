# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Lock screen for i3 with a blurred desktop"
HOMEPAGE="https://github.com/meskarune/i3lock-fancy"
SRC_URI="https://github.com/meskarune/i3lock-fancy/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	media-gfx/imagemagick
	media-gfx/scrot
	x11-apps/xrandr
	x11-misc/i3lock-color
"

src_prepare() {
	default
	sed -i -e "s:/usr/share/i3lock-fancy:${EPREFIX}&:" lock || die
}

src_install() {
	newbin lock i3lock-fancy
	insinto /usr/share/i3lock-fancy
	doins -r icons
	einstalldocs
}
