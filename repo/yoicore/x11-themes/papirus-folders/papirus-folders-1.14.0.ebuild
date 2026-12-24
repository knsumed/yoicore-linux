# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Change the folder colours of the Papirus icon theme"
HOMEPAGE="https://github.com/PapirusDevelopmentTeam/papirus-folders"
SRC_URI="
	https://github.com/PapirusDevelopmentTeam/papirus-folders/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-themes/papirus-icon-theme
"

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" \
		ZSHCOMPDIR="${EPREFIX}/usr/share/zsh/site-functions" install
	einstalldocs
}
