# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Minimal and fast prompt for Zsh"
HOMEPAGE="https://github.com/sindresorhus/pure"
SRC_URI="https://github.com/sindresorhus/pure/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/pure-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
	app-shells/zsh-async
"

src_install() {
	insinto /usr/share/zsh/site-functions
	newins pure.zsh prompt_pure_setup
	einstalldocs
}

pkg_postinst() {
	elog "Add these lines to ~/.zshrc:"
	elog "  autoload -U promptinit; promptinit"
	elog "  prompt pure"
}
