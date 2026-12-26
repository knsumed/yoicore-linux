# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Flat theme for GTK desktops, after Arc"
HOMEPAGE="https://github.com/vinceliuice/Matcha-gtk-theme"
SRC_URI="
	https://github.com/vinceliuice/Matcha-gtk-theme/archive/refs/tags/2025-04-11.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/Matcha-gtk-theme-2025-04-11"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-themes/gtk-engines-murrine
"
BDEPEND="
	dev-lang/sassc
"

src_install() {
	dodir /usr/share/themes
	# root always gets the GtkSourceView styles in the running system
	sed -i -e "s|\"/usr/share/gtksourceview-3.0|\"${ED}/usr/share/gtksourceview-3.0|" install.sh || die
	./install.sh -d "${ED}/usr/share/themes" || die
	einstalldocs
}
