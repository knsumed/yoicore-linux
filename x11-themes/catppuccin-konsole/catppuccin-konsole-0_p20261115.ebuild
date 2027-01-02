# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="a4e18c1c8bba6c283ed3b539100050c3d9a80bee"

DESCRIPTION="Catppuccin colours for Konsole"
HOMEPAGE="https://github.com/catppuccin/konsole"
SRC_URI="https://github.com/catppuccin/konsole/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/konsole-${COMMIT}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	kde-apps/konsole
"

src_install() {
	insinto /usr/share/konsole
	doins themes/*.colorscheme
	einstalldocs
}
