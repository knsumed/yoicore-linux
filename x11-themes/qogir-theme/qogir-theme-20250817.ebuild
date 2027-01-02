# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Flat design theme for GTK desktops"
HOMEPAGE="https://github.com/vinceliuice/Qogir-theme"
SRC_URI="https://github.com/vinceliuice/Qogir-theme/archive/refs/tags/2025-08-17.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Qogir-theme-2025-08-17"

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
