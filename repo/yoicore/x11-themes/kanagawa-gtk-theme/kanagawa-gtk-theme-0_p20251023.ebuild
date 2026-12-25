# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="55ca4ba249eba21f861b9866b71ab41bb8930318"

DESCRIPTION="GTK theme in the Kanagawa colours"
HOMEPAGE="https://github.com/Fausto-Korpsvart/Kanagawa-GKT-Theme"
SRC_URI="https://github.com/Fausto-Korpsvart/Kanagawa-GKT-Theme/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Kanagawa-GKT-Theme-${COMMIT}"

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
