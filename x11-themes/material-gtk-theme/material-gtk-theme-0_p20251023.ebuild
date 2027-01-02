# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="55f4639ad6a9128f885305a60d230c5842711259"

DESCRIPTION="GTK theme in the Material colours"
HOMEPAGE="https://github.com/Fausto-Korpsvart/Material-GTK-Themes"
SRC_URI="https://github.com/Fausto-Korpsvart/Material-GTK-Themes/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Material-GTK-Themes-${COMMIT}"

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
