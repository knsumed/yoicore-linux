# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="c4fdfa62a9eb6941a36b2cd5026fc64123aaa0dd"

DESCRIPTION="GTK theme in the Rose Pine colours"
HOMEPAGE="https://github.com/Fausto-Korpsvart/Rose-Pine-GTK-Theme"
SRC_URI="https://github.com/Fausto-Korpsvart/Rose-Pine-GTK-Theme/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Rose-Pine-GTK-Theme-${COMMIT}"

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
