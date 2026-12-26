# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="6d315e6374cf0947c2dcaa50bf10bd2b264cc550"

DESCRIPTION="Modern theme for GTK with four colour schemes"
HOMEPAGE="https://github.com/vinceliuice/Magnetic-gtk-theme"
SRC_URI="https://github.com/vinceliuice/Magnetic-gtk-theme/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Magnetic-gtk-theme-${COMMIT}"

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
