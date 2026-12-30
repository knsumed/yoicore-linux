# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Icons, fonts and backgrounds of the menus of RetroArch"
HOMEPAGE="https://github.com/libretro/retroarch-assets"
SRC_URI="https://github.com/libretro/retroarch-assets/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="CC-BY-3.0 CC-BY-4.0 Apache-2.0 BitstreamVera OFL-1.1 mplus-fonts"
SLOT="0"
KEYWORDS="amd64"
RESTRICT="mirror"

# Without sounds/: they may not be used commercially
src_install() {
	insinto /usr/share/retroarch/assets
	doins -r branding ctr fonts glui nxrgui ozone pkg rgui switch wallpapers xmb
	einstalldocs
}
