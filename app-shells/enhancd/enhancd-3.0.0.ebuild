# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="cd command with an interactive filter and history"
HOMEPAGE="https://github.com/babarot/enhancd"
SRC_URI="
	https://github.com/babarot/enhancd/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/fzf
"

src_install() {
	insinto /usr/share/enhancd
	doins -r conf.d functions init.sh enhancd.plugin.zsh src
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to your shell configuration:"
	elog "  source /usr/share/enhancd/init.sh"
}
