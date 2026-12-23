# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Flat Material Design theme for GTK desktops"
HOMEPAGE="https://github.com/vinceliuice/vimix-gtk-themes"
SRC_URI="https://github.com/vinceliuice/vimix-gtk-themes/archive/refs/tags/2025-06-20.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Vimix-gtk-themes-2025-06-20"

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
	./install.sh -d "${ED}/usr/share/themes" || die
	einstalldocs
}
