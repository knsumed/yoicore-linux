# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="6c340e058e84c1975a038a8e5d1e384477225dc0"

DESCRIPTION="GTK theme in the Tokyo Night colours"
HOMEPAGE="https://github.com/Fausto-Korpsvart/Tokyonight-GTK-Theme"
SRC_URI="https://github.com/Fausto-Korpsvart/Tokyonight-GTK-Theme/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Tokyonight-GTK-Theme-${COMMIT}"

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
