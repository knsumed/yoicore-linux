# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="GTK theme in the Catppuccin colours"
HOMEPAGE="https://github.com/Fausto-Korpsvart/Catppuccin-GTK-Theme"
SRC_URI="https://github.com/Fausto-Korpsvart/Catppuccin-GTK-Theme/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Catppuccin-GTK-Theme-${PV}"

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
	BATCH_MODE=true themes/install.sh -d "${ED}/usr/share/themes" || die
	einstalldocs
}
