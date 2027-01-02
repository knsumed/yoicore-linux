# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="abb3163c724935af888ba5ea9ac0c4f22afd8048"

DESCRIPTION="Animated themes for SDDM"
HOMEPAGE="https://github.com/Keyitdev/sddm-astronaut-theme"
SRC_URI="https://github.com/Keyitdev/sddm-astronaut-theme/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/sddm-astronaut-theme-${COMMIT}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-qt/qtmultimedia:6
	dev-qt/qtsvg:6
	dev-qt/qtvirtualkeyboard:6
	gui-apps/sddm
"

src_install() {
	insinto /usr/share/sddm/themes/sddm-astronaut-theme
	doins -r Assets Backgrounds Components Main.qml Themes metadata.desktop
	insinto /usr/share/fonts/sddm-astronaut-theme
	doins -r Fonts/.
	einstalldocs
}
