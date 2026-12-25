# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="GTK theme in the style of Fluent Design"
HOMEPAGE="https://github.com/vinceliuice/Fluent-gtk-theme"
SRC_URI="https://github.com/vinceliuice/Fluent-gtk-theme/archive/refs/tags/2025-04-17.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Fluent-gtk-theme-2025-04-17"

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
