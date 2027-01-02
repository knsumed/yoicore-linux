# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Modern and clean theme for GTK desktops"
HOMEPAGE="https://github.com/vinceliuice/Colloid-gtk-theme"
SRC_URI="https://github.com/vinceliuice/Colloid-gtk-theme/archive/refs/tags/2026-08-08.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Colloid-gtk-theme-2026-08-08"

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
