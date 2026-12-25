# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Emoji picker that remembers your favourites, for Wayland and X11"
HOMEPAGE="https://github.com/marty-oehme/bemoji"
SRC_URI="https://github.com/marty-oehme/bemoji/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	net-misc/curl
	|| ( dev-libs/bemenu x11-misc/rofi x11-misc/dmenu gui-apps/fuzzel gui-apps/wofi )
"

src_install() {
	dobin bemoji
	einstalldocs
}
