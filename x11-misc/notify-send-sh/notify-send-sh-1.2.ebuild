# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="notify-send that can update and close notifications"
HOMEPAGE="https://github.com/vlevit/notify-send.sh"
SRC_URI="https://github.com/vlevit/notify-send.sh/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/notify-send.sh-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
	dev-libs/glib:2
"

src_install() {
	dobin notify-action.sh notify-send.sh
	einstalldocs
}
