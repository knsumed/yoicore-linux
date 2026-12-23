# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Remind of the aliases that exist for typed commands"
HOMEPAGE="https://github.com/MichaelAquilina/zsh-you-should-use"
SRC_URI="https://github.com/MichaelAquilina/zsh-you-should-use/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
"

src_install() {
	insinto /usr/share/zsh/plugins/zsh-you-should-use
	doins -r you-should-use.plugin.zsh
	einstalldocs
}
