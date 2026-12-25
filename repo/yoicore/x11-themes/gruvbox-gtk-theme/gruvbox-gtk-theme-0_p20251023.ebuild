# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="578cd220b5ff6e86b078a6111d26bb20ec8c733f"

DESCRIPTION="GTK theme in the Gruvbox colours"
HOMEPAGE="https://github.com/Fausto-Korpsvart/Gruvbox-GTK-Theme"
SRC_URI="https://github.com/Fausto-Korpsvart/Gruvbox-GTK-Theme/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Gruvbox-GTK-Theme-${COMMIT}"

LICENSE="GPL-3"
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
