# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="daaf777ab6d56b9ab94bd5ad3111dcb0255cc46d"

DESCRIPTION="Client of the cheat sheet service cht.sh"
HOMEPAGE="https://github.com/chubin/cheat.sh"
SRC_URI="https://github.com/chubin/cheat.sh/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/cheat.sh-${COMMIT}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/rlwrap
	app-shells/bash
	net-misc/curl
"

src_install() {
	newbin share/cht.sh.txt cht.sh
	einstalldocs
}
