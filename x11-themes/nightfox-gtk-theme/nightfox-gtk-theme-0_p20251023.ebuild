# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="f0212f2aa0d3d6cc0b313020d2d0122f313eafc9"

DESCRIPTION="GTK theme in the Nightfox colours"
HOMEPAGE="https://github.com/Fausto-Korpsvart/Nightfox-GTK-Theme"
SRC_URI="https://github.com/Fausto-Korpsvart/Nightfox-GTK-Theme/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Nightfox-GTK-Theme-${COMMIT}"

LICENSE="AGPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-themes/gtk-engines-murrine
"
BDEPEND="
	dev-lang/sassc
	dev-libs/glib:2
"

src_install() {
	dodir /usr/share/themes
	themes/install.sh -d "${ED}/usr/share/themes" || die
	einstalldocs
}
