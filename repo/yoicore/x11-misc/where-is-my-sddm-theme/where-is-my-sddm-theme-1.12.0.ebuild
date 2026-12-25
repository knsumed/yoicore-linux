# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Minimal and configurable theme for SDDM"
HOMEPAGE="https://github.com/stepanzubkov/where-is-my-sddm-theme"
SRC_URI="https://github.com/stepanzubkov/where-is-my-sddm-theme/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-qt/qtsvg:6
	gui-apps/sddm
"

src_install() {
	insinto /usr/share/sddm/themes
	doins -r where_is_my_sddm_theme
	einstalldocs
}
