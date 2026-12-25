# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Insert and delete matching brackets and quotes in Zsh"
HOMEPAGE="https://github.com/hlissner/zsh-autopair"
SRC_URI="https://github.com/hlissner/zsh-autopair/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
"

src_install() {
	insinto /usr/share/zsh-autopair
	doins -r autopair.zsh zsh-autopair.plugin.zsh
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to your shell configuration:"
	elog "  source /usr/share/zsh-autopair/autopair.zsh"
}
