# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="9b8be4d6648ae9eaae3dd550105081f8c9054825"

DESCRIPTION="GTK theme in the Everforest colours"
HOMEPAGE="https://github.com/Fausto-Korpsvart/Everforest-GTK-Theme"
SRC_URI="https://github.com/Fausto-Korpsvart/Everforest-GTK-Theme/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Everforest-GTK-Theme-${COMMIT}"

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
