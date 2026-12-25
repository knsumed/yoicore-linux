# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Flexible and fast plugin manager for Zsh"
HOMEPAGE="https://github.com/zdharma-continuum/zinit"
SRC_URI="https://github.com/zdharma-continuum/zinit/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
	dev-vcs/git
"

src_compile() { :; }

src_install() {
	insinto /usr/share/zinit
	doins -r *.zsh _zinit share zi-browse-symbol
	einstalldocs
}

pkg_postinst() {
	elog "Add these lines to ~/.zshrc:"
	elog "  declare -A ZINIT; ZINIT[BIN_DIR]=/usr/share/zinit"
	elog "  source /usr/share/zinit/zinit.zsh"
}
