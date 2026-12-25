# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop xdg

DESCRIPTION="Colour picker for wlroots compositors"
HOMEPAGE="https://github.com/jgmdev/wl-color-picker"
SRC_URI="https://github.com/jgmdev/wl-color-picker/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	gnome-extra/zenity
	gui-apps/grim
	gui-apps/slurp
	gui-apps/wl-clipboard
	|| ( media-gfx/imagemagick media-gfx/graphicsmagick[imagemagick] )
"

src_compile() { :; }

src_install() {
	newbin wl-color-picker.sh wl-color-picker
	domenu wl-color-picker.desktop
	doicon -s scalable wl-color-picker.svg
	einstalldocs
}
