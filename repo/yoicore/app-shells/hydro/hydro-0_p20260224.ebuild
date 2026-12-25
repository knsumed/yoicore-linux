# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="f130b55ee3eaf099eccf588e2a62e5447068d120"

DESCRIPTION="Asynchronous prompt for fish"
HOMEPAGE="https://github.com/jorgebucaran/hydro"
SRC_URI="https://github.com/jorgebucaran/hydro/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/hydro-${COMMIT}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/fish
"

src_install() {
	insinto /usr/share/fish/vendor_conf.d
	doins conf.d/*.fish
	insinto /usr/share/fish/vendor_functions.d
	doins functions/*.fish
	einstalldocs
}
