# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Plugin manager for Zsh inspired by oh-my-zsh and Vundle"
HOMEPAGE="https://github.com/zsh-users/antigen"
SRC_URI="https://github.com/zsh-users/antigen/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/zsh
	dev-vcs/git
"

src_configure() { :; }

src_compile() { :; }

src_install() {
	insinto /usr/share/antigen
	doins -r bin/antigen.zsh
	einstalldocs
}

pkg_postinst() {
	elog "Add this line to your shell configuration:"
	elog "  source /usr/share/antigen/antigen.zsh"
}
