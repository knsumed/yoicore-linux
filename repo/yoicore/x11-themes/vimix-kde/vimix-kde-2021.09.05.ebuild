# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Flat Material Design theme for Plasma"
HOMEPAGE="https://github.com/vinceliuice/vimix-kde"
SRC_URI="https://github.com/vinceliuice/vimix-kde/archive/refs/tags/2021-09-05.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Vimix-kde-2021-09-05"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	kde-plasma/plasma-workspace
"
BDEPEND="
	app-shells/bash
"

src_install() {
	# The script writes to the home directory of the user, or refuses root.
	sed -i -e 's:^ROOT_UID=0:ROOT_UID=-1:' \
		-e "s:=\"\$HOME/.local/share:=\"${ED}/usr/share:" \
		-e "s:=\"\$HOME/.config/Kvantum:=\"${ED}/usr/share/Kvantum:" install.sh || die
	HOME="${T}" bash ./install.sh || die
	einstalldocs
}
