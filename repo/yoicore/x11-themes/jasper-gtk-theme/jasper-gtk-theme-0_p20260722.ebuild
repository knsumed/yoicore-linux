# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="ec9f301ee664e59148cff556c2b15fab14d107ce"

DESCRIPTION="Clean and warm theme for GTK"
HOMEPAGE="https://github.com/vinceliuice/Jasper-gtk-theme"
SRC_URI="https://github.com/vinceliuice/Jasper-gtk-theme/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Jasper-gtk-theme-${COMMIT}"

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
