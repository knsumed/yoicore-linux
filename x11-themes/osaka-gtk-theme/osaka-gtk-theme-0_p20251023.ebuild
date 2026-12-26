# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="0faa853682a45868c9e08a5354a4761a187cf101"

DESCRIPTION="GTK theme in the Solarized Osaka colours"
HOMEPAGE="https://github.com/Fausto-Korpsvart/Osaka-GTK-Theme"
SRC_URI="https://github.com/Fausto-Korpsvart/Osaka-GTK-Theme/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Osaka-GTK-Theme-${COMMIT}"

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
